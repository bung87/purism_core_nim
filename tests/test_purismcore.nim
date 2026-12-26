import std/[os, strutils, unittest]
import purismcore

const
  FixturePath = currentSourcePath().parentDir() / "testdata" / "3d8e869a678a1dac.moc3"
  fixtureBytes = staticRead(FixturePath)

proc makeModelFromTempScope(): Model =
  let moc = newMoc(fixtureBytes)
  result = newModel(moc)
  # moc ref goes out of scope here; Model must keep MocObj alive.

suite "Purism Core bindings":

  test "version and metadata":
    check trueVersion() == csmGetTrueVersion()
    when defined(purismAbi5):
      check version() == csmCompatVersionV5
      check (version() and 0xFFFF0000'u32) == 0x05010000'u32
    else:
      check version() == csmCompatVersionV6
    check extendedVersionString().len > 0
    check latestMocVersion() >= csmMocVersion_30

  test "MOC inspection and validation":
    check getMocVersion(fixtureBytes) != csmMocVersion_Unknown
    check hasMocConsistency(fixtureBytes)
    let empty = ""
    check getMocVersion(empty) == csmMocVersion_Unknown
    check not hasMocConsistency(empty)

  test "invalid MOC data raises PurismError":
    expect PurismError:
      discard newMoc("")
    expect PurismError:
      discard newMoc("MOC3" & repeat('\0', 200))
    expect PurismError:
      discard newMoc("not a moc file at all, just some bytes")

  test "MOC alignment, revive, and error string":
    let moc = newMoc(fixtureBytes)
    check (cast[uint](moc.rawMoc()) and 63'u) == 0
    check moc.mocError() == csmError_NoError
    check $csmGetErrorString(csmError_NoError) == "no error"
    moc.close()

  test "high-level model lifecycle and parameter updates":
    let model = makeModelFromTempScope()
    model.update()
    check model.lastError() == csmError_NoError
    check model.parameterCount() == 32
    check model.partCount() > 0
    check model.drawableCount() > 0

    let ids = model.parameterIds()
    check ids.len == model.parameterCount()
    check ids.contains("ParamAngleX")
    check model.parameterIndex("ParamAngleX") >= 0
    check model.parameterIndex("NonExistentParameter") == -1

    let ci = model.canvasInfo()
    check ci.size.X > 0
    check ci.size.Y > 0
    check ci.pixelsPerUnit > 0

    check model.parameterValue("ParamAngleX") == 0.0'f32
    check model.setParameter("ParamAngleX", 15.0'f32)
    check not model.setParameter("DoesNotExist", 1.0'f32)
    model.update()
    check abs(model.parameterValue("ParamAngleX") - 15.0'f32) < 0.001'f32

    # Out-of-range values are clamped by the update pipeline.
    check model.setParameter("ParamAngleX", 500.0'f32)
    model.update()
    check model.parameterValue("ParamAngleX") <= 30.001'f32

    let defaults = model.parameterDefaultValues()
    check defaults[model.parameterIndex("ParamAngleX")] == 0.0'f32

  test "model vertex positions respond to parameter changes":
    let model = makeModelFromTempScope()
    check model.setParameter("ParamAngleX", -25.0'f32)
    model.update()

    let posLeft = model.drawableVertexPositions()
    let counts = model.drawableVertexCounts()
    var movedDrawables = 0
    for i in 0 ..< model.drawableCount():
      let n = int(counts[i])
      if n <= 0: continue
      let before = (posLeft[i][0].X, posLeft[i][0].Y)
      check model.setParameter("ParamAngleX", 25.0'f32)
      model.resetDrawableDynamicFlags()
      model.update()
      let after = (posLeft[i][0].X, posLeft[i][0].Y)
      if before != after:
        inc movedDrawables
        break
    check movedDrawables > 0

  test "render orders, parts, drawables and low-level handles":
    let model = makeModelFromTempScope()
    let raw = model.rawModel()
    check csmGetDrawableCount(raw) == cint(model.drawableCount())
    let orders = model.renderOrders()
    let ids = model.drawableIds()
    check ids.len == model.drawableCount()
    for i in 0 ..< model.drawableCount():
      check orders[i] >= 0
      check orders[i] < cint(model.drawableCount())

    let pids = model.partIds()
    check pids.len == model.partCount()
    let pop = model.partOpacities()
    for i in 0 ..< model.partCount():
      check pop[i] >= 0.0'f32 and pop[i] <= 1.0'f32

    when not defined(purismAbi5):
      let modes = model.drawableBlendModes()
      check modes[0] >= 0
      discard model.parameterRepeats()
      discard model.offscreenCount()
      for i in 0 ..< model.drawableCount():
        discard colorBlendMode(modes[i])
        discard alphaBlendMode(modes[i])

  test "log function callback and level":
    proc logCb(msg: cstring) {.cdecl.} =
      discard msg
    let prev = csmGetLogFunction()
    let prevLevel = getLogLevel()
    setLogFunction(logCb)
    setLogLevel(2)
    check getLogLevel() == 2
    check getLogFunction() != nil
    setLogFunction(nil)
    check getLogFunction() == nil
    setLogFunction(prev)
    setLogLevel(prevLevel)

  test "explicit close is idempotent and use-after-close raises":
    let moc = newMoc(fixtureBytes)
    let model = newModel(moc)
    model.close()
    model.close()
    expect PurismError:
      model.update()
    moc.close()
    moc.close()
