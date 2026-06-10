--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent.Parent["JVM Types"])

const function current(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const NewRandom = self.Class:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			(self.Class.Super :: JVMTypes.JavaVirtualMachineClass):GetMethod("<init>", "()V") or error("***"),
			{ [0] = NewRandom }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewRandom
end

return {
	["current.()Ljava/util/concurrent/ThreadLocalRandom;"] = current
}