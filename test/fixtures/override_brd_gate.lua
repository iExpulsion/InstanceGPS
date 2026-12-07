-- A module adding an item to a gate: one more key that opens Blackrock Depths' Shadowforge Lock (test/brdgate.lua)
InstanceGPS:Override("Test", {
  [230] = { gates = { ["General Angerforge"] = { items = { 60246 } } } },
})
