#!/usr/bin/env python3
with open("lib/features/splash/presentation/splash_screen.dart", "r", encoding="utf-8") as f:
    content = f.read()

# 1. Replace _awaitSessionCheck call in _checkStatus
old1 = "      await _awaitSessionCheck(auth.initAuthCheck());"
new1 = "      await auth.initAuthCheck();"
content = content.replace(old1, new1)

# 2. Remove the _awaitSessionCheck method entirely (including its doc comment)
old2 = """  /// Waits for the session check with a cancellable 10 s bound. Unlike
  /// `Future.timeout`, the owning timer lives on the State so `dispose()` can
  /// cancel it (the test binding fails on any timer left running).
  Future<void> _awaitSessionCheck(Future<void> check) {
    final done = Completer<void>();
    _sessionWaitTimer?.cancel();
    _sessionWaitTimer = Timer(const Duration(seconds: 10), () {
      if (!done.isCompleted) done.complete();
    });
    check.whenComplete(() {
      _sessionWaitTimer?.cancel();
      _sessionWaitTimer = null;
      if (!done.isCompleted) done.complete();
    });
    return done.future;
  }"""

# Remove lines from "/// Waits" through the end of _awaitSessionCheck method
# Find the method and remove it
lines = content.split("\n")
# Find start line of the method
start_idx = None
for i, line in enumerate(lines):
    if '/// Waits for the session check' in line:
        start_idx = i
        break

if start_idx is not None:
    # Find end: the method ends at "  }" that closes the function,
    # but we need to find the closing brace at the right indent level.
    # The method is "Future<void> _awaitSessionCheck(Future<void> check) { ... }"
    # We'll remove from start_idx to the line that has just "  }" at the right level
    # After the method, the next method is "void _cancelTimers"
    # Let's find the _cancelTimers line
    end_idx = None
    for i in range(start_idx, len(lines)):
        if 'void _cancelTimers' in lines[i]:
            end_idx = i
            break
    
    if end_idx is not None:
        # Remove lines from start_idx to end_idx - 1 (the blank line before _cancelTimers)
        # But we need to also remove the blank line at end_idx - 1 if it's just whitespace
        # Actually, let's just remove from start_idx to end_idx - 1 inclusive
        # and the blank line at end_idx
        delete_start = start_idx
        delete_end = end_idx  # exclusive? Let's see
        
        # Check what's at end_idx - 1
        if end_idx > 0 and lines[end_idx - 1].strip() == "":
            # Remove from start_idx to end_idx - 1 (the blank line is at end_idx - 1, we want to keep the one after _cancelTimers)
            # Actually let's just remove start_idx to end_idx - 1 (the blank line before _cancelTimers)
            # and also remove the blank line at end_idx - 1
            # Hmm this is getting confusing. Let me just rebuild.
            pass
    
    # Simpler: just rebuild the content excluding the method
    # The method starts at start_idx and ends before the blank line before _cancelTimers
    # Let me find the _cancelTimers line index
    cancel_line_idx = None
    for i in range(start_idx, len(lines)):
        if lines[i].strip().startswith("void _cancelTimers"):
            cancel_line_idx = i
            break
    
    if cancel_line_idx is not None:
        # Keep lines [0:start_idx] + lines[cancel_line_idx:]
        content = "\n".join(lines[:start_idx] + lines[cancel_line_idx:])

# 3. Replace _cancelTimers method - remove _sessionWaitTimer refs
old3 = """  void _cancelTimers() {
    _navDelayTimer?.cancel();
    _playbackSafetyTimer?.cancel();
    _sessionCapTimer?.cancel();
    _sessionWaitTimer?.cancel();
    _sessionWaitTimer = null;
  }"""

new3 = """  void _cancelTimers() {
    _navDelayTimer?.cancel();
    _playbackSafetyTimer?.cancel();
    _sessionCapTimer?.cancel();
    _logoHoldTimer?.cancel();
  }"""

content = content.replace(old3, new3)

with open("lib/features/splash/presentation/splash_screen.dart", "w", encoding="utf-8") as f:
    f.write(content)

print("Fixed splash timer code")