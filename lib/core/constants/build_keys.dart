/// Keys supplied at build time with `--dart-define-from-file=.env`.
///
/// These end up compiled into the app, so anyone can pull them out of the
/// binary: they are client identifiers, not secrets, and the services behind
/// them must treat every holder as untrusted. What reading them this way
/// avoids is shipping the `.env` file itself as an asset, where every line of
/// it ships verbatim, including anything added later for local tooling (the
/// Rust dryrun reads VTOP credentials from the same file). Only the keys named
/// here are compiled in.
///
/// A build without the flag gets empty strings: the For You feed answers 401
/// and feedback can't be sent, but nothing crashes.
abstract final class BuildKeys {
  static const String wiredashSecret = String.fromEnvironment(
    'WIREDASH_SECRET_KEY',
  );

  static const String forYouApiKey = String.fromEnvironment('FOR_YOU_API_KEY');

  /// Names of the keys this build was compiled without.
  static List<String> get missing => [
    if (wiredashSecret.isEmpty) 'WIREDASH_SECRET_KEY',
    if (forYouApiKey.isEmpty) 'FOR_YOU_API_KEY',
  ];
}
