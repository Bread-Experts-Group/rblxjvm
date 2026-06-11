--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function GetAsync(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const HttpServiceObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const HttpService = (HttpServiceObject:GetField("backingObject", "Ljava/lang/Object;").Value :: any)._OBJECT :: HttpService
	const URLObject = Frame.LocalVariables[1] :: JVMTypes.JavaVirtualMachineObject
	const URLBuffer = (URLObject:GetField("value", "[C").Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer)
	const URL = JVM.DecodeCharBuffer(URLBuffer.Data)
	const NoCache = Frame.LocalVariables[2] :: number ~= 0
	
	warn("Fix up argument 2 (table)")

	const BufferClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "rblx.Buffer", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(BufferClass)
	const BufferInit, Throwable = BufferClass:GetMethodOrJVMError(Frame.Thread, "<init>", "(Ljava/lang/Object;)V")
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(BufferInit)
	const NewBuffer = BufferClass:NewObjectUninitialized()
	const Result = buffer.fromstring(HttpService:GetAsync(URL, NoCache))
	const Wrapper, Throwable = JVM.CreateRBLXWrapper(Frame, Result)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(Wrapper)
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(BufferInit, { [0] = NewBuffer, [1] = Wrapper })
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewBuffer
end

return {
	["GetAsync.(Ljava/lang/String;ZLjava/util/Map;)Lrblx/Buffer;"] = GetAsync
}