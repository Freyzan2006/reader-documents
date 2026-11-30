import 'package:hooks/hooks.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

/// Builds the DjVu decoder in `rust/` and bundles it as the native asset
/// that `djvu_bindings.dart` binds to. Requires rustup on the build machine;
/// the toolchain version comes from `rust/rust-toolchain.toml`.
void main(List<String> args) async {
  await build(args, (input, output) async {
    await const RustBuilder(
      assetName: 'features/documents/data/djvu/djvu_bindings.dart',
    ).run(input: input, output: output);
  });
}
