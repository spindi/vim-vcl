# The version line can follow comments.
vcl 4.1;

import std;
import directors;

C{
  #include <stdio.h>
  static int answer(void) { return 42; }
}C

probe health {
    .url = "/";
    .interval = 5s;
}

backend default {
    .host = "127.0.0.1";
    .probe = health;
}

acl purge {
    "192.0.2.1";
}

sub vcl_init {
    new pool = directors.round_robin();
    pool.add_backend(default);
}

sub vcl_recv {
    set req.backend_hint = pool.backend();
    if (req.method == "PURGE") {
        return (purge);
    }
    set req.http.X = std.tolower(regsub(req.url, "a", "b"));
    return (synth(403, "No"));
}

sub vcl_backend_response {
    set beresp.ttl = 1w;
    set beresp.grace = 1.5h;
    if (beresp.http.Content-Length ~ "x" && beresp.storage == storage.s0) {
        return (retry);
    }
    ban("obj.http.x == " + bereq.url);
}

sub vcl_synth {
    synthetic({"<b>bold</b>"});
    set resp.body = """a "quoted" word""";
    return (deliver);
}
