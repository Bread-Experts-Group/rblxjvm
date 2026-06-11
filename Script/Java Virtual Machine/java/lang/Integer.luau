--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function valueOf(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const NewInteger = self.Class:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			self.Class:GetMethod("<init>", "(I)V") or error("***"),
			{ [0] = NewInteger, [1] = Frame.LocalVariables[0] }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewInteger
end

const function getType(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const ClassObject, Throwable = self.Class.JavaVirtualMachine:GetClassObject(Frame.Thread, self.Class.JavaVirtualMachine.PrimitiveINT)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(ClassObject)
	Frame.Return = ClassObject
end

return {
	["valueOf.(I)Ljava/lang/Integer;"] = valueOf,
	["getType.()Ljava/lang/Class;"] = getType
}