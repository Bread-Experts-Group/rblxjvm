--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function ReadPixelsBuffer(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const Self = (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject):GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const Position = (Frame.LocalVariables[1] :: JVMTypes.JavaVirtualMachineObject):GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const Size = (Frame.LocalVariables[2] :: JVMTypes.JavaVirtualMachineObject):GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	
	const BufferClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "rblx.Buffer", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(BufferClass)

	const Buffer = ((Self :: any)._OBJECT :: EditableImage):ReadPixelsBuffer(
		(Position :: any)._OBJECT,
		(Size :: any)._OBJECT
	)
	const BufferWrapper, Throwable = JVM.CreateRBLXWrapper(Frame, Buffer)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(BufferWrapper)
	const NewBuffer = BufferClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			BufferClass:GetMethod("<init>", "(Ljava/lang/Object;)V") or error("***"),
			{ [0] = NewBuffer, [1] = BufferWrapper }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewBuffer
end

const function getSize(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const BufferObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = BufferObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	
	const Vector2Class, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "rblx.Vector2", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(Vector2Class)
	
	const NewVector2 = Vector2Class:NewObjectUninitialized()
	const V2, Throwable = JVM.CreateRBLXWrapper(Frame, ((BackingObject :: any)._OBJECT :: EditableImage).Size)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(V2)
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			NewVector2.Class:GetMethod("<init>", "(Ljava/lang/Object;)V") or error("**"),
			{ [0] = NewVector2, [1] = V2 }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewVector2
end

return {
	["getSize.()Lrblx/Vector2;"] = getSize,
	["ReadPixelsBuffer.(Lrblx/Vector2;Lrblx/Vector2;)Lrblx/Buffer;"] = ReadPixelsBuffer
}