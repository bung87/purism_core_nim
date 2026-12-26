## Low-level C API bindings to Purism Core.
##
## These declarations map one-to-one to the C functions and constants in
## `PurismCore.h` (the amalgamated `PurismCoreBundle.h` is vendored here).
## By default the Cubism Core 6.0 (`v6`) ABI is compiled in; pass
## `-d:purismAbi5` to compile the `v5` (Cubism Core 5.1) ABI instead.

import std/os

const
  WrapperDir = currentSourcePath().parentDir() / "wrapper"
  BundleHeader = WrapperDir / "PurismCoreBundle.h"

when defined(purismAbi5):
  {.passC: "-DPSM_COMPAT_VERSION=0x05010000L".}

{.passC: "-I" & WrapperDir.}
{.compile: WrapperDir / "purismcore.c".}
when not defined(windows):
  {.passL: "-lm".}

type
  csmVersion* = cuint
  csmMocVersion* = cuint
  csmFlags* = uint8
  csmError* = cint
  csmParameterType* = cint

  csmMoc* {.importc: "csmMoc", header: BundleHeader, incompleteStruct.} = object
  csmModel* {.importc: "csmModel", header: BundleHeader, incompleteStruct.} = object

  csmVector2* {.importc: "csmVector2", header: BundleHeader, bycopy.} = object
    X*: cfloat
    Y*: cfloat

  csmVector4* {.importc: "csmVector4", header: BundleHeader, bycopy.} = object
    X*: cfloat
    Y*: cfloat
    Z*: cfloat
    W*: cfloat

  csmLogFunction* = proc(message: cstring) {.cdecl.}

const
  csmCompatVersionV5* = csmVersion(0x05010000)
  csmCompatVersionV6* = csmVersion(0x06000001)

  csmAlignofMoc* = 64
  csmAlignofModel* = 16

  # Constant drawable flags
  csmBlendAdditive* = 0x01
  csmBlendMultiplicative* = 0x02
  csmIsDoubleSided* = 0x04
  csmIsInvertedMask* = 0x08

  # Dynamic drawable flags
  csmIsVisible* = 0x01
  csmVisibilityDidChange* = 0x02
  csmOpacityDidChange* = 0x04
  csmDrawOrderDidChange* = 0x08
  csmRenderOrderDidChange* = 0x10
  csmVertexPositionsDidChange* = 0x20
  csmBlendColorDidChange* = 0x40

when defined(purismAbi5):
  const
    csmColorBlendType_Normal* = 0
    csmColorBlendType_Add* = 1
    csmColorBlendType_Multiply* = 2
    csmColorBlendType_AddCompatible* = 1
    csmColorBlendType_MultiplyCompatible* = 2
else:
  const
    csmColorBlendType_Normal* = 0
    csmColorBlendType_AddCompatible* = 1
    csmColorBlendType_MultiplyCompatible* = 2
    csmColorBlendType_Add* = 3
    csmColorBlendType_AddGlow* = 4
    csmColorBlendType_Darken* = 5
    csmColorBlendType_Multiply* = 6
    csmColorBlendType_ColorBurn* = 7
    csmColorBlendType_LinearBurn* = 8
    csmColorBlendType_Lighten* = 9
    csmColorBlendType_Screen* = 10
    csmColorBlendType_ColorDodge* = 11
    csmColorBlendType_Overlay* = 12
    csmColorBlendType_SoftLight* = 13
    csmColorBlendType_HardLight* = 14
    csmColorBlendType_LinearLight* = 15
    csmColorBlendType_Hue* = 16
    csmColorBlendType_Color* = 17

    csmAlphaBlendType_Over* = 0
    csmAlphaBlendType_Atop* = 1
    csmAlphaBlendType_Out* = 2
    csmAlphaBlendType_ConjointOver* = 3
    csmAlphaBlendType_DisjointOver* = 4

const
  csmMocVersion_Unknown* = csmMocVersion(0)
  csmMocVersion_30* = csmMocVersion(1)
  csmMocVersion_33* = csmMocVersion(2)
  csmMocVersion_40* = csmMocVersion(3)
  csmMocVersion_42* = csmMocVersion(4)
  csmMocVersion_50* = csmMocVersion(5)
  csmMocVersion_53* = csmMocVersion(6)

  csmError_NoError* = csmError(0)
  csmError_Failed* = csmError(1)
  csmError_ParameterRange* = csmError(2)
  csmError_FileUnrecognized* = csmError(3)
  csmError_FileCorrupt* = csmError(4)
  csmError_InvalidData* = csmError(5)
  csmError_InvalidParameter* = csmError(6)

  csmParameterType_Normal* = csmParameterType(0)
  csmParameterType_BlendShape* = csmParameterType(1)

# Version and logging
proc csmGetVersion*(): csmVersion {.importc, header: BundleHeader, cdecl.}
proc csmGetTrueVersion*(): csmVersion {.importc, header: BundleHeader, cdecl.}
proc csmGetExtendedVersionString*(): cstring {.importc, header: BundleHeader, cdecl.}
proc csmGetLatestMocVersion*(): csmMocVersion {.importc, header: BundleHeader, cdecl.}
proc csmGetMocVersion*(data: pointer, size: cuint): csmMocVersion {.importc, header: BundleHeader, cdecl.}
proc csmHasMocConsistency*(data: pointer, size: cuint): cint {.importc, header: BundleHeader, cdecl.}
proc csmGetLogFunction*(): csmLogFunction {.importc: "psm_nim_get_log_function", cdecl.}
proc csmSetLogFunction*(cb: csmLogFunction) {.importc: "psm_nim_set_log_function", cdecl.}
proc csmGetLogLevel*(): cint {.importc, header: BundleHeader, cdecl.}
proc csmSetLogLevel*(level: cint) {.importc, header: BundleHeader, cdecl.}

# Lifecycle
proc csmReviveMocInPlace*(buf: pointer, size: cuint): ptr csmMoc {.importc, header: BundleHeader, cdecl.}
proc csmGetSizeofModel*(moc: ptr csmMoc): cuint {.importc, header: BundleHeader, cdecl.}
proc csmInitializeModelInPlace*(moc: ptr csmMoc, buf: pointer, size: cuint): ptr csmModel {.importc, header: BundleHeader, cdecl.}
proc csmUpdateModel*(m: ptr csmModel) {.importc, header: BundleHeader, cdecl.}
proc csmReadCanvasInfo*(m: ptr csmModel, size, origin: ptr csmVector2, ppu: ptr cfloat) {.importc, header: BundleHeader, cdecl.}

# Error reporting
proc csmGetMocError*(moc: ptr csmMoc): csmError {.importc, header: BundleHeader, cdecl.}
proc csmGetLastError*(m: ptr csmModel): csmError {.importc, header: BundleHeader, cdecl.}
proc csmGetErrorString*(err: csmError): cstring {.importc, header: BundleHeader, cdecl.}

# Parameters
proc csmGetParameterCount*(m: ptr csmModel): cint {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterIds*(m: ptr csmModel): ptr UncheckedArray[cstring] {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterTypes*(m: ptr csmModel): ptr UncheckedArray[csmParameterType] {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterMinimumValues*(m: ptr csmModel): ptr UncheckedArray[cfloat] {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterMaximumValues*(m: ptr csmModel): ptr UncheckedArray[cfloat] {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterDefaultValues*(m: ptr csmModel): ptr UncheckedArray[cfloat] {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterValues*(m: ptr csmModel): ptr UncheckedArray[cfloat] {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterKeyCounts*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
proc csmGetParameterKeyValues*(m: ptr csmModel): ptr UncheckedArray[ptr UncheckedArray[cfloat]] {.importc, header: BundleHeader, cdecl.}
when not defined(purismAbi5):
  proc csmGetParameterRepeats*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}

# Parts
proc csmGetPartCount*(m: ptr csmModel): cint {.importc, header: BundleHeader, cdecl.}
proc csmGetPartIds*(m: ptr csmModel): ptr UncheckedArray[cstring] {.importc, header: BundleHeader, cdecl.}
proc csmGetPartOpacities*(m: ptr csmModel): ptr UncheckedArray[cfloat] {.importc, header: BundleHeader, cdecl.}
proc csmGetPartParentPartIndices*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
when not defined(purismAbi5):
  proc csmGetPartOffscreenIndices*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}

# Drawables
proc csmGetDrawableCount*(m: ptr csmModel): cint {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableIds*(m: ptr csmModel): ptr UncheckedArray[cstring] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableConstantFlags*(m: ptr csmModel): ptr UncheckedArray[csmFlags] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableDynamicFlags*(m: ptr csmModel): ptr UncheckedArray[csmFlags] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableTextureIndices*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableDrawOrders*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableOpacities*(m: ptr csmModel): ptr UncheckedArray[cfloat] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableMaskCounts*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableMasks*(m: ptr csmModel): ptr UncheckedArray[ptr UncheckedArray[cint]] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableVertexCounts*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableVertexPositions*(m: ptr csmModel): ptr UncheckedArray[ptr UncheckedArray[csmVector2]] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableVertexUvs*(m: ptr csmModel): ptr UncheckedArray[ptr UncheckedArray[csmVector2]] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableIndexCounts*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableIndices*(m: ptr csmModel): ptr UncheckedArray[ptr UncheckedArray[uint16]] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableMultiplyColors*(m: ptr csmModel): ptr UncheckedArray[csmVector4] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableScreenColors*(m: ptr csmModel): ptr UncheckedArray[csmVector4] {.importc, header: BundleHeader, cdecl.}
proc csmGetDrawableParentPartIndices*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
proc csmResetDrawableDynamicFlags*(m: ptr csmModel) {.importc, header: BundleHeader, cdecl.}
when defined(purismAbi5):
  proc csmGetDrawableRenderOrders*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
else:
  proc csmGetDrawableBlendModes*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
  proc csmGetRenderOrders*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}

# Offscreen surfaces (v6 ABI only)
when not defined(purismAbi5):
  proc csmGetOffscreenCount*(m: ptr csmModel): cint {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenBlendModes*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenOpacities*(m: ptr csmModel): ptr UncheckedArray[cfloat] {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenOwnerIndices*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenMultiplyColors*(m: ptr csmModel): ptr UncheckedArray[csmVector4] {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenScreenColors*(m: ptr csmModel): ptr UncheckedArray[csmVector4] {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenMaskCounts*(m: ptr csmModel): ptr UncheckedArray[cint] {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenMasks*(m: ptr csmModel): ptr UncheckedArray[ptr UncheckedArray[cint]] {.importc, header: BundleHeader, cdecl.}
  proc csmGetOffscreenConstantFlags*(m: ptr csmModel): ptr UncheckedArray[csmFlags] {.importc, header: BundleHeader, cdecl.}
