--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function valueOf(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const NewDouble = self.Class:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			self.Class:GetMethod("<init>", "()V") or error("***"),
			{ [0] = NewDouble }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	NewDouble:GetField("value", "Z").Value = Frame.LocalVariables[0]
	Frame.Return = NewDouble
end

return {
	["valueOf.(Z)Ljava/lang/Boolean;"] = valueOf
}