// Called before replacing TOML or stopping the service. No network mutations.
let v4=ARGV[0], ip4=ARGV[1], pp4=ARGV[2], v6=ARGV[3], ip6=ARGV[4], pp6=ARGV[5];
let trusted=ARGV[6], timeout=ARGV[7], assigned=ARGV[8];
let external = false, networks = [], families = {};
function fail(reason) { warn(reason + "\n"); exit(1); }
function listener(on, addr, pp, size) {
    if (on != '1') return;
    let bytes = iptoarr(addr);
    if (!bytes || length(bytes) != size) fail('Invalid listener address');
    let ip = arrtoip(bytes);
    if (ip != '::' && ip != '0.0.0.0' && !(size == 4 && bytes[0] == 127) &&
        index(split(assigned, '\n'), ip) < 0)
        fail('Listener address not assigned locally');
    if (size == 16 && (match(ip, /^::ffff:/) || match(ip, /^fe[89ab]/)))
        fail('Mapped or link-local listener requires a different bind address');
    if (!(size == 4 && bytes[0] == 127) && ip != '::1') external = true;
    if (pp == '1') families[size] = true;
}
listener(v4, ip4, pp4, 4);
listener(v6, ip6, pp6, 16);
if (v4 != '1' && v6 != '1') fail('Enable at least one IP family');
if (length(keys(families))) {
    if (!match(timeout, /^[1-9][0-9]{0,4}$/) || int(timeout) > 60000)
        fail('Invalid PROXY timeout');
    for (let net in split(trim(trusted), /[ \t\n]+/)) {
        let pair = split(net, '/'), addr = iptoarr(pair[0]);
        if (!addr || length(pair) > 2) fail('Invalid trusted IP/CIDR');
        let bits = length(addr) * 8, prefix = bits;
        if (length(pair) == 2) {
            if (!match(pair[1], /^[1-9][0-9]{0,2}$/) || int(pair[1]) > bits)
                fail('Invalid or unrestricted trusted range');
            prefix = int(pair[1]);
        }
        for (let i = prefix; i < bits; i++)
            if (addr[i >> 3] & (128 >> (i % 8))) fail('CIDR contains host bits');
        push(networks, arrtoip(addr) + '/' + prefix);
        delete families[length(addr)];
    }
    if (!length(networks) || length(keys(families))) fail('Missing trusted proxy for listener family');
}
printf("%d %J\n", external ? 1 : 0, networks);
