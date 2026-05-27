function FindProxyForURL(url, host) {
    // Chi claude.ai va anthropic.com di qua SSH tunnel SOCKS5
    var PROXY = "SOCKS5 127.0.0.1:1080; SOCKS 127.0.0.1:1080; DIRECT";

    var proxyDomains = [
        "claude.ai",
        "anthropic.com",
        "cafeincode.com"
    ];

    for (var i = 0; i < proxyDomains.length; i++) {
        if (dnsDomainIs(host, proxyDomains[i]) || host === proxyDomains[i]) {
            return PROXY;
        }
    }

    // Tat ca cac site khac (jira, google, ...) di thang qua mang LG
    return "DIRECT";
}
