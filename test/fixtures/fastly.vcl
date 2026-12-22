# A Fastly service. The word table in a comment is only a comment.
pragma optional_param geoip_opt_in true;
C!
W!

table redirects STRING {
    "/old": "/new",
    "/a//b": "/c"
}

acl office {
    "192.0.2.0"/24;
    !"192.0.2.9";
}

backend F_Host_1 {
    .host = "example.com";
    .connect_timeout = 1.5s;
    .ssl_check_cert = always;
    .probe = {
        .request = "HEAD / HTTP/1.1"
            "Host: example.com";
        .interval = 100ms;
    }
}

director pool random {
    .quorum = 50%;
    { .backend = F_Host_1; .weight = 1; }
}

penaltybox pb { }

/*
 * A block comment with { an open brace
 */
sub vcl_recv {
    #FASTLY recv
    declare local var.count INTEGER;
    set var.count = -1;
    set var.count += 0x1F;
    if (req.restarts <var.max && !req.http.Fastly-FF) {
        set req.backend = F_Host_1;
        set req.http.Path = "back\";
        set req.http.X-Geo = client.geo.country_code "%u{1F600}%20";
    } else if (req.url.path ~ "^/(a|b)/{2}" ||
        client.ip ~ office) {
        error 601 table.lookup(redirects, req.url.path, "none");
    }
    // req.url.pathological is not a variable
    set req.http.A = req.url.pathological;
    set req.http.B = req.http.Cookie:session
        digest.hash_sha256("x")
        re.group.1;
    set req.backend.healthy = backend.F_Host_1.healthy;
    switch (req.http.Host) {
        case "a.example.com":
            esi;
            break;
        default:
            restart;
            break;
    }
    call custom_log;
    return(lookup);
}

sub vcl_error {
    if (obj.status == 601) {
        synthetic {"<html><body class="x">Moved</body></html>"};
        return (deliver);
    }
    synthetic {JSON"
{ "a": {"b": 1}, "c": "}" }
"JSON};
    synthetic {"
<p>{ Several
<b>lines</b></p>
"};
    return (deliver);
}

sub vcl_log
{
    log {"syslog "} req.service_id {" fastly :: "} now;
}
