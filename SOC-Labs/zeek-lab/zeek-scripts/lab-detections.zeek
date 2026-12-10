@load base/frameworks/notice
@load base/protocols/http
@load base/protocols/dns
@load base/protocols/conn

module LabDetections;

export {
    redef enum Notice::Type += {
        Cleartext_HTTP_Basic_Auth,
        Suspicious_Scanner_User_Agent,
        Possible_HTTP_Beacon_URI,
        Long_DNS_Tunnel_Query,
    };
}

event http_header(c: connection, is_orig: bool, original_name: string, name: string, value: string) {
    if ( ! is_orig ) return;

    if ( name == "AUTHORIZATION" && /^Basic /i in value ) {
        NOTICE([
            $note=Cleartext_HTTP_Basic_Auth,
            $conn=c,
            $msg=fmt("Cleartext HTTP Basic Authorization header observed from %s to %s", c$id$orig_h, c$id$resp_h),
            $identifier=cat(c$id$orig_h, c$id$resp_h)
        ]);
    }

    if ( name == "USER-AGENT" && /(sqlmap|nikto|nuclei|zeek-lab-scanner)/i in value ) {
        NOTICE([
            $note=Suspicious_Scanner_User_Agent,
            $conn=c,
            $msg=fmt("Suspicious scanner User-Agent (%s) from %s", value, c$id$orig_h),
            $identifier=cat(c$id$orig_h, value)
        ]);
    }
}

event http_request(c: connection, method: string, original_URI: string, unescaped_URI: string, version: string) {
    if ( /\/beacon\/|\/c2\//i in unescaped_URI ) {
        NOTICE([
            $note=Possible_HTTP_Beacon_URI,
            $conn=c,
            $msg=fmt("Suspicious HTTP C2/beacon URI (%s %s) from %s", method, unescaped_URI, c$id$orig_h),
            $identifier=cat(c$id$orig_h, unescaped_URI)
        ]);
    }
}

event dns_request(c: connection, msg: dns_msg, query: string, qtype: count, qclass: count) {
    if ( |query| > 55 ) {
        NOTICE([
            $note=Long_DNS_Tunnel_Query,
            $conn=c,
            $msg=fmt("Suspiciously long DNS query (%d chars): %s", |query|, query),
            $identifier=cat(c$id$orig_h, query)
        ]);
    }
}
