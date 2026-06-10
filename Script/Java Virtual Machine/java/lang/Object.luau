--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function getClass(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const Return, Throwable = self.Class.JavaVirtualMachine:GetClassObject(Frame.Thread, (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject).Class)
	Frame.Return = Return
	Frame.Exception = Throwable
end

return {
	["getClass.()Ljava/lang/Class;"] = getClass
}