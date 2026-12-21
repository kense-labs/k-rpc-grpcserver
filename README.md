# k-rpc-grpcserver

English | [简体中文](README.zh-CN.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE) [![K >= 0.8.5](https://img.shields.io/badge/K-%3E%3D0.8.5-0f766e.svg)](https://github.com/kense-labs/klang) [![Version](https://img.shields.io/badge/version-v0.2.2-1d4ed8.svg)](CHANGELOG.md) [![E2E Coverage](https://img.shields.io/badge/E2E%20Coverage-100.00%25-16a34a.svg)](tests/e2e.k) [![TLC Verified](https://img.shields.io/badge/TLC%201.7.4-PASS%20x2-16a34a.svg)](verification/README.md)

**K0464** · Pure-K **服务调用服务端** library (`网络服务 / 服务通信`) for the [Kense K Language Ecosystem](https://github.com/kense-labs/kense/tree/main/ecosystem).

## Overview

服务端在已连接套接字接收 HTTP/2 明文一元调用，检查路由并发送响应或错误状态。每条连接仅流 1，调用方关闭传入的连接。支持 HPACK 静态索引、字面值及 Huffman、拆分 DATA、取消后的交付抑制。发送消息最多 16379 字节，接收最多 65530 字节和 128 帧。不支持动态索引、跨帧头块、压缩、TLS、多路复用或流式 RPC，未联调真实 CRI。

## Architecture

- **Public Facade**: [`rpc_grpcserver.k`](rpc_grpcserver.k) (`namespace rpc_grpcserver;`) exposes stable domain types, diagnostics, and primary APIs.
- **Isolated Internals**: [`internal/`](internal/) (`server_h2.k`) encapsulates core algorithms and invariants in package-scoped namespaces for collision-free multi-package imports.
- **Zero Native/FFI Dependencies**: 100% pure K (`>=0.8.5`), offline-lockable via `k.kcl` + `k.lock`.

## Installation & Usage

Install via the K package manager (`k >= 0.8.5`) with SemVer range resolution:

```sh
k add kense-labs/k-rpc-grpcserver --version "^0.2.2"
k lock
k audit
```

Import the root module in your K source file:

```k
import rpc_grpcserver;
```

See [`tests/e2e.k`](tests/e2e.k) for complete runnable end-to-end examples covering normal flows, error diagnostics, and isolated replay.

## Verification & Quality Gates

| Gate | Status | Evidence |
| --- | --- | --- |
| Pure-K Purity | **PASS** (zero FFI / foreign code) | [`rpc_grpcserver.k`](rpc_grpcserver.k) |
| End-to-End Tests | **PASS** (**100.00%** `.k` line coverage via `clang --coverage` + `llvm-cov`) | [`tests/e2e.k`](tests/e2e.k) |
| Formal Verification | **PASS x2** (500 bounded observations, TLC 1.7.4 `Prefix` & `Full`, `able-to-fail`, `escape-hatches: 0`) | [`verification/README.md`](verification/README.md) |
| Mutation Testing | **KILLED** (single-site source mutant caught with recorded counterexample) | [`verification/contract.json`](verification/contract.json) |
| Package & SemVer | **PASS** (`k lock`, `k audit`, `k build -O3 --lto --cpu=native`, `k publish --dry-run`, consumer install verified) | [`k.kcl`](k.kcl) · [`CHANGELOG.md`](CHANGELOG.md) |
| Performance | **PASS** (`-O3 --lto --cpu=native`, BCE-optimized pure K) | [`k.kcl`](k.kcl) |


Run all checks locally:

```sh
k task ci
```

Verification domain: 消息长度和配额各 0–4 字节，成功、取消、不可用及两种非法状态，正常、压缩标志、截断与多余字节。独立检查交付、阶段及失败输出。按观察编号轮转检查独立 HPACK 样本的每个前缀，作为额外后置条件。套接字回环覆盖分帧、断开、错误流号、超时和限额，网络时序不在模型内。

## Versioning & Documentation

This package follows [SemVer 2.0.0](https://semver.org/) and the [K Ecosystem Versioning Policy](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md).

- [CHANGELOG](CHANGELOG.md) · [Architecture & Design](DESIGN.md) · [API Specification](API.md) · [Acceptance Criteria](ACCEPTANCE.md)

## License

Licensed under the [MIT License](LICENSE).
