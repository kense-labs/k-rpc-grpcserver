import net;
import os;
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

    // Independent HTTP/2 peer with Huffman-coded headers and a split message prefix.
    let l = net::listen_tcp("127.0.0.1", 0); assert(l > 0); defer net::close(l);
    for mode in 5 { loopback(l, mode); }
    // Exercise SETTINGS IDs 2/4/5, PING, plain strings, indexed other, HPACK int >=127 & overflow, and frame limit (128)
    {
        var lpath = str("/s.v/"); for j in 130 { lpath.push(97); }
        let fd = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); let peer = net::accept(l, 1000);
        assert(fd > 0 && peer > 0); defer net::close(fd); defer net::close(peer);
        var w = str("PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n");
        w.append("\x00\x00\x12\x04\x00\x00\x00\x00\x00\x00\x02\x00\x00\x00\x00\x00\x04\x00\x01\x00\x00\x00\x05\x00\x00\x40\x00");
        w.append("\x00\x00\x08\x06\x00\x00\x00\x00\x00\x01\x02\x03\x04\x05\x06\x07\x08");
        // HEADERS: :method POST (0x83), :scheme http (0x86), :path plain lpath (0x04 0x7f (lpath.len-127) lpath), indexed other 15 (0x8f), content-type plain, te plain
        var hdr = str("\x83\x86\x04\x7f"); hdr.push((lpath.len - 127) as u8); hdr.append(lpath);
        hdr.append("\x8f\x0f\x10\x10application/grpc\x00\x02te\x08trailers");
        w.push(0); w.push((hdr.len >> 8) as u8); w.push((hdr.len & 255) as u8); w.append("\x01\x04\x00\x00\x00\x01"); w.append(hdr);
        w.append("\x00\x00\x05\x00\x01\x00\x00\x00\x01\x00\x00\x00\x00\x00");
        assert(net::write_all(peer, w) && net::shutdown_write(peer));
        var c = rpc_grpcserver::Call { .. }; var out = str("");
        assert(rpc_grpcserver::accept_h2(c, fd, lpath, 64, clock_ns() + 1000000000, out) == 0);
    }
    {
        for kind in 2 {
            let fd = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); let peer = net::accept(l, 1000);
            assert(fd > 0 && peer > 0); defer net::close(fd); defer net::close(peer);
            var w = str("PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n\x00\x00\x00\x04\x00\x00\x00\x00\x00");
            if kind == 0 { w.append("\x00\x00\x06\x01\x04\x00\x00\x00\x01\x00\x7f\x80\x80\x80\x80"); }
            else { for j in 128 { w.append("\x00\x00\x00\x04\x01\x00\x00\x00\x00"); } }
            assert(net::write_all(peer, w) && net::shutdown_write(peer));
            var c = rpc_grpcserver::Call { .. }; var out = str("");
            assert(rpc_grpcserver::accept_h2(c, fd, path, 64, clock_ns() + 1000000000, out) == 8);
        }
    }
    print("E2E OK");
}
fn loopback(l: i64, mode: i64) {
    let fd = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); assert(fd > 0); defer net::close(fd);
    let peer = net::accept(l, 1000); assert(peer > 0); defer net::close(peer);
    var wire = str("\x50\x52\x49\x20\x2a\x20\x48\x54\x54\x50\x2f\x32\x2e\x30\x0d\x0a\x0d\x0a\x53\x4d\x0d\x0a\x0d\x0a\x00\x00\x00\x04\x00\x00\x00\x00\x00\x00\x00\x3d\x01\x04\x00\x00\x00\x01\x83\x86\x41\x86\xa0\xe4\x1d\x13\x9d\x09\x44\x99\x62\xcb\x6a\x49\xa9\x2a\xfd\xc2\xbe\xdb\x6a\x49\xa9\x2e\xe2\xd9\xdc\xc4\x2b\x1c\x4b\x62\x0c\x7a\xbf\x5f\x8b\x1d\x75\xd0\x62\x0d\x26\x3d\x4c\x4d\x65\x64\x40\x82\x49\x7f\x86\x4d\x83\x35\x05\xb1\x1f\x00\x00\x03\x00\x00\x00\x00\x00\x01\x00\x00\x00\x00\x00\x09\x00\x01\x00\x00\x00\x01\x00\x07\x0a\x05\x30\x2e\x31\x2e\x30");
    if mode == 1 { wire.pop(); }
    if mode == 2 { wire[41] = 3; }
    if mode != 3 { assert(net::write(peer, wire) == wire.len); assert(net::shutdown_write(peer)); }
    var out = str("keep"); let limit = if mode == 4 { 6 } else { 64 };
    let ms = if mode == 3 { 10 } else { 1000 };

    var c = rpc_grpcserver::Call { .. };
    let rc = rpc_grpcserver::accept_h2(c, fd, "/runtime.v1.RuntimeService/Version", limit, clock_ns() + ms * 1000000, out);
    if mode == 0 { assert(rpc_grpcserver::reply_h2(c, fd, "", 0, clock_ns() + 1000000000) == 0); }
    else { assert(c.phase == 0); }

    if mode == 0 { assert(rc == 0 && out[4..] == "\x0a\x05\x30.1.0"); }
    else { assert(out[..] == "keep"); if mode == 2 { assert(rc == 8); } else if mode == 4 { assert(rc == 3); } else { assert(rc == 7); } }
}
