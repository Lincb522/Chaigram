"""Host-native compilers; iOS deployment slices and the Lean runtime are unchanged."""
load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")

_WASI_SDK_BUILD = """
exports_files(["bin/clang++"])
filegroup(
    name = "all_files",
    srcs = glob(["bin/**", "lib/**", "share/**"]),
    visibility = ["//visibility:public"],
)
"""

# Release hashes: github.com/leanprover/lean4/releases/expanded_assets/v4.34.1
# and github.com/WebAssembly/wasi-sdk/releases/expanded_assets/wasi-sdk-33.
def _chaigram_tools(ctx):
    intel = ctx.os.arch in ("x86_64", "amd64")
    lean = "lean-4.34.1-darwin" if intel else "lean-4.34.1-darwin_aarch64"
    wasi = "wasi-sdk-33.0-x86_64-macos" if intel else "wasi-sdk-33.0-arm64-macos"
    http_archive(
        name = "lean_toolchain",
        urls = ["https://github.com/leanprover/lean4/releases/download/v4.34.1/" + lean + ".tar.zst"],
        sha256 = "c2fee70250444e46c1106a27bddfef948d1e563eef431eaac05bb946b2f73d3a" if intel else "65f22a4f047738ec742667b3247e836a86ebf06eabc12655c3dee00637e37866",
        strip_prefix = lean,
        build_file = Label("//build-system/lean:lean_toolchain.BUILD"),
    )
    http_archive(
        name = "wasi_sdk_macos",
        urls = ["https://github.com/WebAssembly/wasi-sdk/releases/download/wasi-sdk-33/" + wasi + ".tar.gz"],
        sha256 = "18f3f201ba9734e6a4455b0b6410690395a55e9ffa9f6f5066f66083a94b93b3" if intel else "85c997a2665ead91673b5bb88b7d0df3fc8900df3bfa244f720d478187bbdc78",
        strip_prefix = wasi,
        build_file_content = _WASI_SDK_BUILD,
    )
    return ctx.extension_metadata(reproducible = True)

chaigram_tools = module_extension(
    implementation = _chaigram_tools,
    arch_dependent = True,
)
