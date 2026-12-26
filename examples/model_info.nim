import std/[os, strformat, strutils]
import purismcore

proc main() =
  if paramCount() < 1:
    quit("Usage: model_info <model.moc3> [ParamAngleX value]", QuitFailure)

  let path = paramStr(1)
  let moc = loadMocFile(path)
  let model = moc.newModel()

  echo fmt"Purism Core {extendedVersionString()} (compat 0x{version():X})"
  echo fmt"MOC version: {getMocVersion(readFile(path))}"
  echo fmt"Parameters: {model.parameterCount()}, Parts: {model.partCount()}, Drawables: {model.drawableCount()}"

  let ci = model.canvasInfo()
  echo fmt"Canvas: {ci.size.X}x{ci.size.Y} origin=({ci.origin.X}, {ci.origin.Y}) ppu={ci.pixelsPerUnit}"

  let angle = if paramCount() >= 2: parseFloat(paramStr(2)).float32 else: 15.0'f32
  if model.setParameter("ParamAngleX", angle):
    echo fmt"Set ParamAngleX to {angle}"
  else:
    echo "ParamAngleX not present in model"

  model.update()

  let orders = model.renderOrders()
  let opacities = model.drawableOpacities()
  for i in 0 ..< min(10, model.drawableCount()):
    echo fmt"  drawable[{i}] order={orders[i]} opacity={opacities[i]:.3f}"

when isMainModule:
  main()
