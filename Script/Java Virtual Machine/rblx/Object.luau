--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function getClassName(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const DataModelObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = DataModelObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const NewString, Throwable = self.Class.JavaVirtualMachine:CreateString(
		Frame.Thread,
		((BackingObject :: any)._OBJECT :: Object).ClassName
	)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	Frame.Return = NewString
end

return {
	["getClassName.()Ljava/lang/String;"] = getClassName
}