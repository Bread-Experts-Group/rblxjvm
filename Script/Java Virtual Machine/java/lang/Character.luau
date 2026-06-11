--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function valueOf(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const NewCharacter = self.Class:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			(self.Class.Super :: JVMTypes.JavaVirtualMachineClass):GetMethod("<init>", "()V") or error("***"),
			{ [0] = NewCharacter }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	NewCharacter:GetField("value", "C").Value = Frame.LocalVariables[0]
	Frame.Return = NewCharacter
end

const function getType(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const ClassObject, Throwable = self.Class.JavaVirtualMachine:GetClassObject(Frame.Thread, self.Class.JavaVirtualMachine.PrimitiveCHAR)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(ClassObject)
	Frame.Return = ClassObject
end

return {
	["valueOf.(C)Ljava/lang/Character;"] = valueOf,
	["getType.()Ljava/lang/Class;"] = getType
}