import std;
import rpc_grpcserver from "..";
fn main() {
    let path = "/runtime.v1.RuntimeService/Version";
    let body = "\x0a\x05\x30.1.0";
    let packet = "\0\0\0\0\x07\x0a\x05\x30.1.0";
    for i in 3 {
        var c = rpc_grpcserver::Call { .. }; var x = str("x"); var y = str("y");
        assert(rpc_grpcserver::bind_service(c, "/bad/", packet, 7, x) == 1 && x[..] == "x");
        assert(rpc_grpcserver::bind_service(c, path, packet, 7, x) == 0 && x[1..] == body);
        assert(rpc_grpcserver::finish(c, body, 17, y) == 5 && c.phase == 1);
        assert(rpc_grpcserver::finish(c, body, 0, y) == 0 && y[1..] == packet);
        assert(rpc_grpcserver::finish(c, body, 0, y) == 2 && !rpc_grpcserver::cancel(c));
        var d = rpc_grpcserver::Call { .. }; var z = str("");
        assert(rpc_grpcserver::bind_service(d, path, packet, 7, z) == 0 && rpc_grpcserver::cancel(d));
        assert(rpc_grpcserver::finish(d, body, 0, z) == 2 && z[..] == body && c.status == 0);
    }
    var b = str("keep"); assert(rpc_grpcserver::decode("\0\0\0\0\0\0\0\0\0\0", 0, b) == 4 && b[..] == "keep");
    var big = str(""); for j in 256 { big.push(65); }
    var framed = str(""); assert(rpc_grpcserver::encode(big, 256, framed) == 0 && framed[0..5] == "\0\0\0\x01\0");
    assert(rpc_grpcserver::decode(framed, 256, b) == 0 && b[4..] == big[..]);
    print("E2E OK");
}
