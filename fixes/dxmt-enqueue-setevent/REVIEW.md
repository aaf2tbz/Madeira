# Review: dxmt-enqueue-setevent-1
Review: pending (laptop compile check + second review, via the build thread).
Checklist:
- Class at d3d11_device.cpp:1479 owns d3d11_device_ (used by CreateSwapChain below it) - confirm GetImmediateContextPrivate() is reachable there.
- Flush1 takes the context mutex; confirm EnqueueSetEvent is never called with that mutex held (would deadlock).
- env::getEnvVar comes from util_env.hpp (already included via util_mullion_fix.hpp).
- Golden games unchanged: nothing calls EnqueueSetEvent unless the app asks for it.
