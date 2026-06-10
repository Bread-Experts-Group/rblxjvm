--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

local Stored = ""
const function getStringData(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const String = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const StringBuffer = String:GetField("value", "[C").Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
	Frame.Return = StringBuffer
end

return {
	["getStringData.(Ljava/lang/String;)[C"] = getStringData
}