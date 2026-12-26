## Nim wrapper for Purism Core, the open-source Live2D Cubism Core reimplementation.
##
## Purism Core is compiled directly from its amalgamated C source into your
## binary; no prebuilt library or shared library installation is needed.
##
## The default build targets the Cubism Core 6.0 (`v6`) ABI. Compile with
## `-d:purismAbi5` for the Cubism Core 5.1 (`v5`) ABI.
##
## The C API (`csm*` procedures, constants, and `csm*` types) is re-exported from
## `purismcore/raw`, while the high-level `Moc` and `Model` ref types below manage
## aligned buffers and MOC lifetimes automatically.

import purismcore/raw
export raw

type
  PurismError* = object of CatchableError
    code*: csmError

  MocObj = object
    rawBuf: pointer
    alignedBuf: pointer
    size: cuint
    handle: ptr csmMoc

  Moc* = ref MocObj
    ## A revived MOC3 file. Keeps its backing buffer alive until all models
    ## created from it have also been released.

  ModelObj = object
    moc: Moc
    rawBuf: pointer
    alignedBuf: pointer
    size: cuint
    handle: ptr csmModel

  Model* = ref ModelObj
    ## A model instance initialized in place. Holds a reference to its MOC.
    ## Like the underlying C API, a Model must not be used concurrently from
    ## multiple threads.

proc `=destroy`(m: var MocObj) =
  if m.rawBuf != nil:
    dealloc(m.rawBuf)
    m.rawBuf = nil
    m.alignedBuf = nil
    m.handle = nil

proc `=destroy`(m: var ModelObj) =
  if m.rawBuf != nil:
    dealloc(m.rawBuf)
    m.rawBuf = nil
    m.alignedBuf = nil
    m.handle = nil

proc allocAligned(size, alignment: int): tuple[raw, aligned: pointer] =
  let raw = alloc0(size + alignment)
  let alignedInt = (cast[uint](raw) + uint(alignment - 1)) and not uint(alignment - 1)
  result = (raw: raw, aligned: cast[pointer](alignedInt))

proc raisePurism(code: csmError, msg: string) {.noreturn.} =
  var e = newException(PurismError, msg)
  e.code = code
  raise e

proc checkHandle(m: Moc): ptr csmMoc =
  if m == nil or m.handle == nil:
    raise newException(PurismError, "Moc is closed or uninitialized")
  result = m.handle

proc checkHandle(m: Model): ptr csmModel =
  if m == nil or m.handle == nil:
    raise newException(PurismError, "Model is closed or uninitialized")
  result = m.handle

# Version and logging

proc version*(): csmVersion = csmGetVersion()
  ## ABI compatibility version (0x06000001 for v6, 0x05010000 for v5).

proc trueVersion*(): csmVersion = csmGetTrueVersion()
  ## Purism Core implementation version.

proc extendedVersionString*(): string = $csmGetExtendedVersionString()

proc latestMocVersion*(): csmMocVersion = csmGetLatestMocVersion()

proc setLogFunction*(cb: csmLogFunction) = csmSetLogFunction(cb)
proc getLogFunction*(): csmLogFunction = csmGetLogFunction()
proc setLogLevel*(level: int) = csmSetLogLevel(cint(level))
proc getLogLevel*(): int = int(csmGetLogLevel())

# MOC validation and loading

proc getMocVersion*(data: openArray[byte]): csmMocVersion =
  if data.len == 0:
    return csmMocVersion_Unknown
  result = csmGetMocVersion(unsafeAddr data[0], cuint(data.len))

proc getMocVersion*(data: string): csmMocVersion =
  if data.len == 0:
    return csmMocVersion_Unknown
  result = csmGetMocVersion(unsafeAddr data[0], cuint(data.len))

proc hasMocConsistency*(data: openArray[byte]): bool =
  if data.len == 0:
    return false
  result = csmHasMocConsistency(unsafeAddr data[0], cuint(data.len)) != 0

proc hasMocConsistency*(data: string): bool =
  if data.len == 0:
    return false
  result = csmHasMocConsistency(unsafeAddr data[0], cuint(data.len)) != 0

proc initMoc(src: pointer, size: int): Moc =
  if src == nil or size <= 0:
    raisePurism(csmError_FileUnrecognized, "MOC3 data is empty")
  if uint64(size) > uint64(high(cuint)):
    raisePurism(csmError_InvalidData, "MOC3 data is larger than 4 GiB")
  let (rawBuf, alignedBuf) = allocAligned(size, csmAlignofMoc)
  copyMem(alignedBuf, src, size)
  let handle = csmReviveMocInPlace(alignedBuf, cuint(size))
  if handle == nil:
    var code = csmError_FileCorrupt
    if size >= 64: # sizeof(psm__moc3_header); last_error lives inside the header
      code = csmGetMocError(cast[ptr csmMoc](alignedBuf))
    dealloc(rawBuf)
    raisePurism(code, "Failed to revive MOC3: " & $csmGetErrorString(code))
  result = Moc(rawBuf: rawBuf, alignedBuf: alignedBuf, size: cuint(size), handle: handle)

proc newMoc*(data: openArray[byte]): Moc =
  ## Copies MOC3 bytes into a 64-byte-aligned buffer and revives them.
  if data.len == 0:
    raisePurism(csmError_FileUnrecognized, "MOC3 data is empty")
  result = initMoc(unsafeAddr data[0], data.len)

proc newMoc*(data: string): Moc =
  ## Copies MOC3 bytes from a binary string into a 64-byte-aligned buffer and revives them.
  if data.len == 0:
    raisePurism(csmError_FileUnrecognized, "MOC3 data is empty")
  result = initMoc(unsafeAddr data[0], data.len)

proc loadMocFile*(path: string): Moc =
  ## Loads a `.moc3` file from disk and revives it.
  let data = readFile(path)
  result = newMoc(data)

proc close*(m: Moc) =
  ## Releases the MOC buffer immediately. Only call this after all models
  ## created from this MOC have been closed or released.
  if m != nil:
    m.handle = nil
    if m.rawBuf != nil:
      dealloc(m.rawBuf)
      m.rawBuf = nil
      m.alignedBuf = nil

proc rawMoc*(m: Moc): ptr csmMoc =
  ## Returns the underlying `csmMoc*` handle for use with `csm*` procedures.
  result = m.checkHandle()

proc mocError*(m: Moc): csmError = csmGetMocError(m.checkHandle())

# Model lifecycle

proc newModel*(moc: Moc): Model =
  ## Allocates a 16-byte-aligned model buffer and initializes it in place.
  let h = moc.checkHandle()
  let modelSize = int(csmGetSizeofModel(h))
  if modelSize <= 0:
    raise newException(PurismError, "Invalid model buffer size reported by csmGetSizeofModel")
  let (rawBuf, alignedBuf) = allocAligned(modelSize, csmAlignofModel)
  let modelHandle = csmInitializeModelInPlace(h, alignedBuf, cuint(modelSize))
  if modelHandle == nil:
    let err = csmGetMocError(h)
    dealloc(rawBuf)
    raisePurism(err, "Failed to initialize model: " & $csmGetErrorString(err))
  result = Model(moc: moc, rawBuf: rawBuf, alignedBuf: alignedBuf,
    size: cuint(modelSize), handle: modelHandle)

proc close*(m: Model) =
  ## Releases the model buffer immediately. Calling update or setters afterwards
  ## raises `PurismError`.
  if m != nil:
    m.handle = nil
    if m.rawBuf != nil:
      dealloc(m.rawBuf)
      m.rawBuf = nil
      m.alignedBuf = nil
      m.moc = nil

proc rawModel*(m: Model): ptr csmModel =
  ## Returns the underlying `csmModel*` handle for use with `csm*` procedures.
  result = m.checkHandle()

proc lastError*(m: Model): csmError = csmGetLastError(m.checkHandle())

proc lastErrorString*(m: Model): string = $csmGetErrorString(m.lastError())

proc update*(m: Model) =
  ## Runs the full deformation and drawable evaluation pipeline.
  csmUpdateModel(m.checkHandle())

proc resetDrawableDynamicFlags*(m: Model) =
  csmResetDrawableDynamicFlags(m.checkHandle())

proc canvasInfo*(m: Model): tuple[size, origin: csmVector2, pixelsPerUnit: float32] =
  var s, o: csmVector2
  var ppu: cfloat
  csmReadCanvasInfo(m.checkHandle(), addr s, addr o, addr ppu)
  result = (size: s, origin: o, pixelsPerUnit: float32(ppu))

# Parameters

proc parameterCount*(m: Model): int = int(csmGetParameterCount(m.checkHandle()))

proc parameterIds*(m: Model): seq[string] =
  let h = m.checkHandle()
  let n = int(csmGetParameterCount(h))
  let ids = csmGetParameterIds(h)
  result = newSeqOfCap[string](n)
  for i in 0 ..< n:
    result.add($ids[i])

proc parameterIndex*(m: Model, id: string): int =
  ## Returns the index of a parameter by ID, or -1 if not found.
  let h = m.checkHandle()
  let n = int(csmGetParameterCount(h))
  let ids = csmGetParameterIds(h)
  for i in 0 ..< n:
    if $ids[i] == id:
      return i
  result = -1

proc parameterTypes*(m: Model): ptr UncheckedArray[csmParameterType] =
  csmGetParameterTypes(m.checkHandle())

proc parameterMinimumValues*(m: Model): ptr UncheckedArray[float32] =
  cast[ptr UncheckedArray[float32]](csmGetParameterMinimumValues(m.checkHandle()))

proc parameterMaximumValues*(m: Model): ptr UncheckedArray[float32] =
  cast[ptr UncheckedArray[float32]](csmGetParameterMaximumValues(m.checkHandle()))

proc parameterDefaultValues*(m: Model): ptr UncheckedArray[float32] =
  cast[ptr UncheckedArray[float32]](csmGetParameterDefaultValues(m.checkHandle()))

proc parameterValues*(m: Model): ptr UncheckedArray[float32] =
  ## Writable parameter array. Write values and then call `update`.
  cast[ptr UncheckedArray[float32]](csmGetParameterValues(m.checkHandle()))

proc parameterKeyCounts*(m: Model): ptr UncheckedArray[cint] =
  csmGetParameterKeyCounts(m.checkHandle())

proc parameterKeyValues*(m: Model): ptr UncheckedArray[ptr UncheckedArray[cfloat]] =
  csmGetParameterKeyValues(m.checkHandle())

when not defined(purismAbi5):
  proc parameterRepeats*(m: Model): ptr UncheckedArray[cint] =
    csmGetParameterRepeats(m.checkHandle())

proc parameterValue*(m: Model, id: string): float32 =
  ## Reads a parameter value by ID. Raises `KeyError` if the ID is unknown.
  let idx = m.parameterIndex(id)
  if idx < 0:
    raise newException(KeyError, "Unknown parameter ID: " & id)
  result = m.parameterValues()[idx]

proc setParameter*(m: Model, id: string, value: float32): bool =
  ## Sets a parameter value by ID and returns true, or returns false when the
  ## parameter ID does not exist. Call `update` to apply changes.
  let idx = m.parameterIndex(id)
  if idx < 0:
    return false
  m.parameterValues()[idx] = value
  result = true

# Parts

proc partCount*(m: Model): int = int(csmGetPartCount(m.checkHandle()))

proc partIds*(m: Model): seq[string] =
  let h = m.checkHandle()
  let n = int(csmGetPartCount(h))
  let ids = csmGetPartIds(h)
  result = newSeqOfCap[string](n)
  for i in 0 ..< n:
    result.add($ids[i])

proc partOpacities*(m: Model): ptr UncheckedArray[float32] =
  ## Writable part opacities array (`0 ..< partCount`).
  cast[ptr UncheckedArray[float32]](csmGetPartOpacities(m.checkHandle()))

proc partParentIndices*(m: Model): ptr UncheckedArray[cint] =
  csmGetPartParentPartIndices(m.checkHandle())

when not defined(purismAbi5):
  proc partOffscreenIndices*(m: Model): ptr UncheckedArray[cint] =
    csmGetPartOffscreenIndices(m.checkHandle())

# Drawables

proc drawableCount*(m: Model): int = int(csmGetDrawableCount(m.checkHandle()))

proc drawableIds*(m: Model): seq[string] =
  let h = m.checkHandle()
  let n = int(csmGetDrawableCount(h))
  let ids = csmGetDrawableIds(h)
  result = newSeqOfCap[string](n)
  for i in 0 ..< n:
    result.add($ids[i])

proc drawableConstantFlags*(m: Model): ptr UncheckedArray[csmFlags] =
  csmGetDrawableConstantFlags(m.checkHandle())

proc drawableDynamicFlags*(m: Model): ptr UncheckedArray[csmFlags] =
  csmGetDrawableDynamicFlags(m.checkHandle())

proc drawableTextureIndices*(m: Model): ptr UncheckedArray[cint] =
  csmGetDrawableTextureIndices(m.checkHandle())

proc drawableDrawOrders*(m: Model): ptr UncheckedArray[cint] =
  csmGetDrawableDrawOrders(m.checkHandle())

proc drawableOpacities*(m: Model): ptr UncheckedArray[float32] =
  cast[ptr UncheckedArray[float32]](csmGetDrawableOpacities(m.checkHandle()))

proc drawableMaskCounts*(m: Model): ptr UncheckedArray[cint] =
  csmGetDrawableMaskCounts(m.checkHandle())

proc drawableMasks*(m: Model): ptr UncheckedArray[ptr UncheckedArray[cint]] =
  csmGetDrawableMasks(m.checkHandle())

proc drawableVertexCounts*(m: Model): ptr UncheckedArray[cint] =
  csmGetDrawableVertexCounts(m.checkHandle())

proc drawableVertexPositions*(m: Model): ptr UncheckedArray[ptr UncheckedArray[csmVector2]] =
  csmGetDrawableVertexPositions(m.checkHandle())

proc drawableVertexUvs*(m: Model): ptr UncheckedArray[ptr UncheckedArray[csmVector2]] =
  csmGetDrawableVertexUvs(m.checkHandle())

proc drawableIndexCounts*(m: Model): ptr UncheckedArray[cint] =
  csmGetDrawableIndexCounts(m.checkHandle())

proc drawableIndices*(m: Model): ptr UncheckedArray[ptr UncheckedArray[uint16]] =
  csmGetDrawableIndices(m.checkHandle())

proc drawableMultiplyColors*(m: Model): ptr UncheckedArray[csmVector4] =
  csmGetDrawableMultiplyColors(m.checkHandle())

proc drawableScreenColors*(m: Model): ptr UncheckedArray[csmVector4] =
  csmGetDrawableScreenColors(m.checkHandle())

proc drawableParentPartIndices*(m: Model): ptr UncheckedArray[cint] =
  csmGetDrawableParentPartIndices(m.checkHandle())

proc renderOrders*(m: Model): ptr UncheckedArray[cint] =
  ## ABI-independent render order array: wraps `csmGetRenderOrders` on v6 and
  ## `csmGetDrawableRenderOrders` on v5.
  when defined(purismAbi5):
    result = csmGetDrawableRenderOrders(m.checkHandle())
  else:
    result = csmGetRenderOrders(m.checkHandle())

when not defined(purismAbi5):
  proc drawableBlendModes*(m: Model): ptr UncheckedArray[cint] =
    csmGetDrawableBlendModes(m.checkHandle())

  proc colorBlendMode*(packed: cint): int = int(packed and 0xFF)
  proc alphaBlendMode*(packed: cint): int = int((packed shr 8) and 0xFF)

  # Offscreen surfaces

  proc offscreenCount*(m: Model): int = int(csmGetOffscreenCount(m.checkHandle()))
  proc offscreenBlendModes*(m: Model): ptr UncheckedArray[cint] = csmGetOffscreenBlendModes(m.checkHandle())
  proc offscreenOpacities*(m: Model): ptr UncheckedArray[float32] =
    cast[ptr UncheckedArray[float32]](csmGetOffscreenOpacities(m.checkHandle()))
  proc offscreenOwnerIndices*(m: Model): ptr UncheckedArray[cint] = csmGetOffscreenOwnerIndices(m.checkHandle())
  proc offscreenMultiplyColors*(m: Model): ptr UncheckedArray[csmVector4] = csmGetOffscreenMultiplyColors(m.checkHandle())
  proc offscreenScreenColors*(m: Model): ptr UncheckedArray[csmVector4] = csmGetOffscreenScreenColors(m.checkHandle())
  proc offscreenMaskCounts*(m: Model): ptr UncheckedArray[cint] = csmGetOffscreenMaskCounts(m.checkHandle())
  proc offscreenMasks*(m: Model): ptr UncheckedArray[ptr UncheckedArray[cint]] = csmGetOffscreenMasks(m.checkHandle())
  proc offscreenConstantFlags*(m: Model): ptr UncheckedArray[csmFlags] = csmGetOffscreenConstantFlags(m.checkHandle())
