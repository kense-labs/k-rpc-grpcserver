namespace rpc_grpcserver;
import std;
import .internal.server_h2;
import net;
struct Call { phase: i64 = 0, limit: i64 = 0, status: i64 = -1 }
inline fn grpcserver_diagnostic(rc: i64) -> const u8[:] {
    if rc == 7 { return "socket closed or timed out"; } if rc == 8 { return "unsupported or malformed HTTP/2 stream"; } if rc == 0 { return "ok"; } if rc == 1 { return "invalid service path or limit"; } if rc == 2 { return "call inactive or already used"; } if rc == 3 { return "message exceeds limit"; } if rc == 4 { return "expected one uncompressed message"; } if rc == 5 { return "invalid grpc-status"; } return "remote error";
}
inline fn valid_path(path: const u8[:]) -> bool {
    if path.len < 4 || path[0] != 47 { return false; }
    var method = false; var begin = true;
    for j in path.len - 1 {
        let c = path[j + 1];
        if c == 47 || c == 46 {
            if begin || method { return false; } if c == 47 { method = true; } begin = true;
        } else {
            if !(c == 95 || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || (!begin && c >= 48 && c <= 57)) { return false; } begin = false;
        }
    }
    return method && !begin;
}
inline fn cancel(call: Call&) -> bool {
    if call.phase != 1 { return false; } call.phase = 3; call.status = 1; return true;
}
inline fn encode(msg: const u8[:], limit: i64, out: u8[>..]&) -> i64 {
    if msg.len > 4294967295 || msg.len > limit { return 3; }
    var packet = str(""); packet.push(0);
    for i in 4 { packet.push(((msg.len >> (24 - 8 * i)) & 255) as u8); }
    packet.append(msg); out.append(packet); return 0;
}
inline fn decode(packet: const u8[:], limit: i64, out: u8[>..]&) -> i64 {
    if packet.len < 5 || packet[0] != 0 { return 4; }
    var size: i64 = 0; for j in 4 { size = size * 256 + packet[j + 1]; }
    if size > limit { return 3; }
    if packet.len - 5 != size { return 4; }
    out.append(packet[5..]); return 0;
}
inline fn bind_service(call: Call&, path: const u8[:], input: const u8[:], limit: i64, out: u8[>..]&) -> i64 {
    if call.phase != 0 { return 2; }
    if limit < 0 || limit > 4294967295 || !valid_path(path) { return 1; }
    let rc = decode(input, limit, out);
    if rc == 0 { call.phase = 1; call.limit = limit; }
    return rc;
}
inline fn finish(call: Call&, input: const u8[:], status: i64, out: u8[>..]&) -> i64 {
    if call.phase != 1 { return 2; }
    if status < 0 || status > 16 { return 5; }
    if status != 0 { call.phase = 2; call.status = status; return 0; }
    let rc = encode(input, call.limit, out);
    if rc == 0 { call.phase = 2; call.status = 0; }
    return rc;
}
// The caller owns fd and must close it after a single exchange.
inline fn accept_h2(c: Call&, fd: i64, path: const u8[:], limit: i64, until: i64, out: u8[>..]&) -> i64 {
    if c.phase != 0 { return 2; }
    if !valid_path(path) || path.len > 4096 || limit < 0 || limit > 65530 { return 1; }
    var packet = str(""); var status: i64 = -1;
    let rc = server_h2::receive(fd, until, true, path, limit, packet, status); if rc != 0 { return rc; }
    return bind_service(c, path, packet, limit, out);
}
inline fn reply_h2(c: Call&, fd: i64, input: const u8[:], status: i64, until: i64) -> i64 {
    if status == 0 && input.len > 16379 { return 3; }
    var packet = str(""); var next = c; let rc = finish(next, input, status, packet); if rc != 0 { return rc; }
    var wire = str(""); if !server_h2::response_bytes(packet, status, wire) { return 8; }
    if !server_h2::send(fd, until, wire) { return 7; } c = next; return 0;
}
