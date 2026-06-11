--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function fromUri(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const URI = (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject):GetField("value", "[C")
	const URIValue = URI.Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
	const URIString = JVM.DecodeCharBuffer(URIValue.Data)
	
	const ContentWrapper, Throwable = JVM.CreateRBLXWrapper(Frame, Content.fromUri(URIString))
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(ContentWrapper)
	const NewContent = self.Class:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			self.Class:GetMethod("<init>", "(Ljava/lang/Object;)V") or error("***"),
			{ [0] = NewContent, [1] = ContentWrapper }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewContent
end

return {
	["fromUri.(Ljava/lang/String;)Lrblx/Content;"] = fromUri
}