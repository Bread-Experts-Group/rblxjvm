--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent.Parent["Java Virtual Machine"])

local Stored = ""
const function printStr(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const String = Frame.LocalVariables[1] :: JVMTypes.JavaVirtualMachineObject
	const StringBuffer = String.Fields["value"].Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
	const Decoded = JVM.DecodeCharBuffer(StringBuffer.Data)
	local NextLine = string.find(Decoded, '\n')
	local LastLine = 0
	while NextLine do
		warn(Stored .. string.sub(Decoded, LastLine, NextLine - 1))
		Stored = ""
		LastLine = NextLine
		NextLine = string.find(Decoded, '\n', LastLine + 1)
	end
	Stored = Stored .. string.sub(Decoded, LastLine + 1)
end

return {
	["print.(Ljava/lang/String;)V"] = printStr
}