--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function getType(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const ClassObject, Throwable = self.Class.JavaVirtualMachine:GetClassObject(Frame.Thread, self.Class.JavaVirtualMachine.PrimitiveSHORT)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(ClassObject)
	Frame.Return = ClassObject
end

return {
	["getType.()Ljava/lang/Class;"] = getType
}