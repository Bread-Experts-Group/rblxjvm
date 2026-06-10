--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function newInternal(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = JVM.CreateRBLXWrapper(Frame, Vector2.new(Frame.LocalVariables[0] :: number, Frame.LocalVariables[2] :: number))
end

return {
	["newInternal.(DD)Ljava/lang/Object;"] = newInternal
}