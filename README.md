# k-rpc-grpcserver

K0464 · 服务调用服务端 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

服务端在已连接套接字接收 HTTP/2 明文一元调用，检查路由并发送响应或错误状态。每条连接仅流 1，调用方关闭传入的连接。支持 HPACK 静态索引、字面值及 Huffman、拆分 DATA、取消后的交付抑制。发送消息最多 16379 字节，接收最多 65530 字节和 128 帧。不支持动态索引、跨帧头块、压缩、TLS、多路复用或流式 RPC，未联调真实 CRI。

## 使用与验证

在消费项目运行 `k add kense-labs/k-rpc-grpcserver` 和 `k lock`，然后在源码中使用 `import rpc_grpcserver;`。

[实现](rpc_grpcserver.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

消息长度和配额各 0–4 字节，成功、取消、不可用及两种非法状态，正常、压缩标志、截断与多余字节。独立检查交付、阶段及失败输出。按观察编号轮转检查独立 HPACK 样本的每个前缀，作为额外后置条件。套接字回环覆盖分帧、断开、错误流号、超时和限额，网络时序不在模型内。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
