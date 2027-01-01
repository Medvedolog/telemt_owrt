"""Render with the packaged helper, then route real TLS ClientHellos on loopback."""
import os, socket, ssl, subprocess as sp, tempfile, time, shutil
from pathlib import Path

helper = Path('files/telemt-web-frontend').read_text()
stub = """
config_load() { :; }
config_get() { eval "val=\\${cfg_${2}_${3}-\\$4}"; export "$1=$val"; }
config_get_bool() { config_get "$@"; }
config_foreach() { "$1" site; }
config_list_foreach() { "$3" 127.0.0.1/32; }
"""
with tempfile.TemporaryDirectory() as d:
    os.chdir(d)
    sp.run(['openssl','req','-x509','-newkey','rsa:2048','-nodes','-subj','/CN=web.test',
            '-keyout','key','-out','crt'],check=True,stderr=sp.DEVNULL)
    Path('bundle').write_bytes(Path('crt').read_bytes()+Path('key').read_bytes())
    script = helper.replace('. /lib/functions.sh',stub).replace('/var/run/',d+'/').replace('/etc/telemt-haproxy.pem',d+'/bundle')
    script = script.replace('    require_haproxy_ssl\n','')  # render on hosts without HAProxy too
    Path('frontend').write_text(script)
    def render(ok=True, **kw):
        cfg=dict(web_enabled=1,web_tls_terminator='haproxy',web_haproxy_route='shared',
                 web_haproxy_sites='site.test:35446',site_host='web.test',general_domain='mt.test',
                 general_listen_ipv4_addr='127.0.0.1',general_proxy_protocol_ipv4=1,
                 general_proxy_protocol_trusted_cidrs='127.0.0.1/32',general_public_port=443,
                 general_port=35444,web_listener_port=35445,web_haproxy_cert=d+'/bundle')
        cfg.update(kw)
        result=sp.run(['sh','frontend','render'],env=dict(os.environ,**{'cfg_'+k:str(v) for k,v in cfg.items()}),
                      capture_output=True,text=True)
        assert (result.returncode==0)==ok,(kw,result.stderr,result.stdout)
        return result.stdout.replace('bind :443','bind 127.0.0.1:35443')
    for bad in [dict(general_domain='WEB.test'),dict(general_port=443),dict(general_auto_fw=1),
                dict(general_listen_ipv6=1),dict(general_proxy_protocol_ipv4=0),
                dict(general_proxy_protocol_trusted_cidrs='0.0.0.0/0'),dict(web_haproxy_sites='mt.test:8080'),
                dict(web_haproxy_sites='a.test:443'),dict(web_haproxy_bind=':443\nfoo'),dict(site_host='a.test\nbar')]:
        render(False,**bad)
    web=render(web_haproxy_route='web')
    fake=render(web_haproxy_route='fake',web_enabled=0,web_haproxy_cert='')
    assert 'telemt_mt' not in web and 'telemt_web_https' not in fake
    assert 'bind [::]:443' in render(web_haproxy_bind='[::]:443')
    print('Route validation passed',flush=True)
    if not shutil.which('haproxy'):
        if os.getenv('CI'): raise RuntimeError('Missing HAProxy')
        print('No HAProxy, runtime tests skipped')
        raise SystemExit
    def validate(cfg):
        Path('cfg').write_text(cfg)
        sp.run(['haproxy','-c','-f','cfg'],check=True)
    validate(web)
    validate(fake)
    def listener(port):
        s=socket.socket()
        s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
        s.bind(('127.0.0.1',port))
        s.settimeout(4)
        s.listen()
        return s
    mt,backend,site=map(listener,(35444,35445,35446))
    def connect():
        return socket.create_connection(('127.0.0.1',35443),timeout=4)
    def hello(host):
        out=ssl.MemoryBIO()
        tls=ssl.create_default_context().wrap_bio(ssl.MemoryBIO(),out,server_hostname=host)
        try: tls.do_handshake()
        except ssl.SSLWantReadError: pass
        return out.read()
    for version in ('v2','v1'):
        validate(render(web_haproxy_proxy_version=version,web_haproxy_unknown='first' if version=='v1' else 'reject'))
        proc=sp.Popen(['haproxy','-db','-f','cfg'])
        try:
            for n in range(50):
                try: connect().close(); break
                except OSError: time.sleep(.1)
            raw=hello('mt.test')
            with connect() as c:
                c.sendall(raw[:8]); time.sleep(.05); c.sendall(raw[8:])
                with mt.accept()[0] as peer:
                    peer.settimeout(3)
                    stream=peer.makefile('rb')
                    if version=='v1': assert stream.readline().startswith(b'PROXY TCP4 127.0.0.1 ')
                    else:
                        h=stream.read(16)
                        assert h[:12]==bytes.fromhex('0d0a0d0a000d0a515549540a')
                        assert stream.read(int.from_bytes(h[14:],'big'))[:4]==socket.inet_aton('127.0.0.1')
                    assert stream.read(len(raw))==raw
                    stream.close()
            for name in ('site.test','unknown.test'):
                with connect() as c:
                    payload=hello(name)
                    c.sendall(payload)
                    if version=='v2' and name=='unknown.test':
                        try: assert c.recv(1)==b''
                        except ConnectionResetError: pass
                    else:
                        with site.accept()[0] as peer:
                            peer.settimeout(3)
                            assert peer.recv(len(payload),socket.MSG_WAITALL)==payload
            with ssl.create_default_context(cafile='crt').wrap_socket(connect(),server_hostname='web.test') as c:
                c.sendall(b'GET / HTTP/1.1\r\nHost: web.test\r\nX-Forwarded-For: 192.0.2.3\r\n\r\n')
                while True:
                    peer=backend.accept()[0]
                    peer.settimeout(3)
                    req=peer.recv(4096).lower()
                    if req: break
                    peer.close()
                with peer:
                    assert b'x-forwarded-for: 127.0.0.1' in req and b'192.0.2.3' not in req,req
                    peer.sendall(b'HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK')
                    assert b'200 OK' in c.recv(1024)
            print('Shared TLS, PROXY',version,'and HTTPS passed')
        finally:
            proc.terminate()
            proc.wait(timeout=5)
