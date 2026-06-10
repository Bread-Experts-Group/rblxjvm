--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function CreateEditableImageAsync(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const AssetServiceObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const AssetService = (AssetServiceObject:GetField("backingObject", "Ljava/lang/Object;").Value :: any)._OBJECT :: AssetService
	const ContentObject = Frame.LocalVariables[1] :: JVMTypes.JavaVirtualMachineObject
	const Content = (ContentObject:GetField("backingObject", "Ljava/lang/Object;").Value :: any)._OBJECT :: Content
	
	warn("Fix up argument 2 (table)")
	const EditableImageClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "rblx.EditableImage", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(EditableImageClass)
	
	const Wrapper, Throwable = JVM.CreateRBLXWrapper(Frame, AssetService:CreateEditableImageAsync(Content, {}))
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(Wrapper)

	const EditableImage = EditableImageClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			self.Class:GetMethod("<init>", "(Ljava/lang/Object;)V") or error("***"),
			{ [0] = EditableImage, [1] = Wrapper }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = EditableImage
end

return {
	["CreateEditableImageAsync.(Lrblx/Content;Ljava/util/Map;)Lrblx/EditableImage;"] = CreateEditableImageAsync
}