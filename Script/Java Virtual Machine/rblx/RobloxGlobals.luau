--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])

const function getGame(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const ObjectClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Object", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(ObjectClass)
	const RBLX = ObjectClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			ObjectClass:GetMethod("<init>", "()V") or error("***"),
			{ [0] = ObjectClass }
		)
	)
	;(RBLX :: any)._OBJECT = game
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end

	const JVMClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "rblx.DataModel", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(JVMClass)
	const JVMObject = JVMClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			JVMClass:GetMethod("<init>", "(Ljava/lang/Object;)V") or error("***"),
			{ [0] = JVMObject, [1] = RBLX }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = JVMObject
end

return {
	["getGame.()Lrblx/DataModel;"] = getGame
}