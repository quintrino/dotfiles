# Prints the SHA-256 fingerprint of the TLS certificate on ip:53317. The perl alarm stops
# s_client from hanging when the server waits on a client certificate.
function __lsc_fingerprint
    perl -e 'alarm 3; exec @ARGV' openssl s_client -connect $argv[1]:53317 </dev/null 2>/dev/null \
        | openssl x509 -noout -fingerprint -sha256 2>/dev/null | string replace -r '^.*=' ''
end
