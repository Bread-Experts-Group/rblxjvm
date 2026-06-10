--!strict
const JVMTypes = require(script.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent["Java Virtual Machine"])

const function create(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = JVM.CreateRBLXWrapper(Frame, buffer.create(Frame.LocalVariables[0] :: number))
end

const function copy(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const TargetObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const TargetBackingObject = TargetObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const SourceObject = Frame.LocalVariables[2] :: JVMTypes.JavaVirtualMachineObject
	const SourceBackingObject = SourceObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject

	const TargetOffset = Frame.LocalVariables[1] :: number
	const SourceOffset = Frame.LocalVariables[3] :: number
	const Count = Frame.LocalVariables[4] :: number
	
	buffer.copy(
		(TargetBackingObject :: any)._OBJECT :: buffer, TargetOffset,
		(SourceBackingObject :: any)._OBJECT :: buffer, SourceOffset,
		Count
	)
end

const function len(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const BufferObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = BufferObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	Frame.Return = buffer.len((BackingObject :: any)._OBJECT)
end

const function readu8(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const BufferObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = BufferObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const Offset = Frame.LocalVariables[1] :: number
	Frame.Return = buffer.readu8((BackingObject :: any)._OBJECT, Offset)
end

const function readi32(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const BufferObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = BufferObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const Offset = Frame.LocalVariables[1] :: number
	Frame.Return = buffer.readi32((BackingObject :: any)._OBJECT, Offset)
end

const function readf32(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const BufferObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = BufferObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const Offset = Frame.LocalVariables[1] :: number
	Frame.Return = buffer.readf32((BackingObject :: any)._OBJECT, Offset)
end

const function writei32(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const BufferObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = BufferObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const Offset = Frame.LocalVariables[1] :: number
	const Value = Frame.LocalVariables[2] :: number
	buffer.writei32((BackingObject :: any)._OBJECT, Offset, Value)
end

const function writef32(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const BufferObject = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const BackingObject = BufferObject:GetField("backingObject", "Ljava/lang/Object;").Value :: JVMTypes.JavaVirtualMachineObject
	const Offset = Frame.LocalVariables[1] :: number
	const Value = Frame.LocalVariables[2] :: number
	buffer.writef32((BackingObject :: any)._OBJECT, Offset, Value)
end

return {
	["create.(I)Ljava/lang/Object;"] = create,
	["copy.(Lrblx/Buffer;ILrblx/Buffer;II)V"] = copy,

	["len.()I"] = len,
	["readu8.(I)I"] = readu8,
	["readi32.(I)I"] = readi32,
	["readf32.(I)F"] = readf32,
	["writei32.(II)V"] = writei32,
	["writef32.(IF)V"] = writef32
}