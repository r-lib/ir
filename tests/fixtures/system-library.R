# Model an R installation with packages installed in its default library.
local({
  others <- setdiff(.libPaths(), .Library)
  unlockBinding(".Library", baseenv())
  assign(".Library", Sys.getenv("IR_TEST_SYSTEM_LIBRARY"), baseenv())
  lockBinding(".Library", baseenv())
  .libPaths(others)
})
