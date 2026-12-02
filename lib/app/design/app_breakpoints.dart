/// Width breakpoints for the responsive personal shell.
///
/// Compact keeps the existing bottom navigation. Medium uses a top bar and
/// expanded uses a 88 px navigation rail. Detail routes stay outside the shell.
abstract final class AppBreakpoints {
  static const double compactMax = 720;
  static const double mediumMax = 1100;

  static bool isCompact(double width) => width < compactMax;

  static bool isMedium(double width) =>
      width >= compactMax && width < mediumMax;

  static bool isExpanded(double width) => width >= mediumMax;
}
