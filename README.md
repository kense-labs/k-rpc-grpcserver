# k-rpc-grpcserver

K0464 · 服务调用服务端 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

服务端在已连接套接字接收 HTTP/2 明文一元调用，检查路由并发送响应或错误状态。每条连接仅流 1，调用方关闭传入的连接。支持 HPACK 静态索引、字面值及 Huffman、拆分 DATA、取消后的交付抑制。发送消息最多 16379 字节，接收最多 65530 字节和 128 帧。不支持动态索引、跨帧头块、压缩、TLS、多路复用或流式 RPC，未联调真实 CRI。

## 架构与安装

根门面 [`rpc_grpcserver.k`](rpc_grpcserver.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import rpc_grpcserver;`：

```sh
k add kense-labs/k-rpc-grpcserver --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](rpc_grpcserver.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：消息长度和配额各 0–4 字节，成功、取消、不可用及两种非法状态，正常、压缩标志、截断与多余字节。独立检查交付、阶段及失败输出。按观察编号轮转检查独立 HPACK 样本的每个前缀，作为额外后置条件。套接字回环覆盖分帧、断开、错误流号、超时和限额，网络时序不在模型内。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
