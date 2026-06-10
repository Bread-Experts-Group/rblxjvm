--!strict
const JVM = require(script.Parent.Parent.Parent.Parent["Java Virtual Machine"])
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])

const function getStandardOutStream(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const PrintStreamClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "jdk.internal.NativeStandardOutputPrintStream", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(PrintStreamClass)
	const NewPrintStream = PrintStreamClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			PrintStreamClass:GetMethod("<init>", "()V") or error("***"),
			{ [0] = NewPrintStream }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewPrintStream
end

const function getStandardErrStream(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const PrintStreamClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "jdk.internal.NativeStandardErrorPrintStream", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(PrintStreamClass)
	const NewPrintStream = PrintStreamClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			PrintStreamClass:GetMethod("<init>", "()V") or error("***"),
			{ [0] = NewPrintStream }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = NewPrintStream
end

const function arraycopy(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const Source = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject
	const SourcePos = Frame.LocalVariables[1] :: number
	const Destination = Frame.LocalVariables[2] :: JVMTypes.JavaVirtualMachineObject
	const DestPos = Frame.LocalVariables[3] :: number
	const Length = Frame.LocalVariables[4] :: number

	local ExceptionClass: JVMTypes.JavaVirtualMachineClass?, ExceptionMessage: string? = nil, nil
	
	const DestinationNull = Destination == JVM.NULL
	if DestinationNull or Source == JVM.NULL then
		const NullPointerExceptionClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.NullPointerException")
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(NullPointerExceptionClass)
		ExceptionClass = NullPointerExceptionClass
		if DestinationNull then
			ExceptionMessage = "dest is null"
		else
			ExceptionMessage = "src is null"
		end
	end
	
	if not ExceptionClass then
		const DestinationNotArray = Destination.Class.Type ~= "ARRAY"
		if DestinationNotArray then
			const ArrayStoreExceptionClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.ArrayStoreException")
			if Throwable then
				Frame.Exception = Throwable
				return
			end
			assert(ArrayStoreExceptionClass)
			ExceptionClass = ArrayStoreExceptionClass
			if DestinationNotArray then
				ExceptionMessage = `dest is not an array, type ({JVM.ClassFileNameToBinaryName(Destination.Class.File.ThisClass.Name.Value)})`
			else
				ExceptionMessage = `src is not an array, type ({JVM.ClassFileNameToBinaryName(Source.Class.File.ThisClass.Name.Value)})`
			end
		end
	end
	
	if not ExceptionClass then
		const Destination = Destination :: JVMTypes.JavaVirtualMachineArrayObject
		const Source = Source :: JVMTypes.JavaVirtualMachineArrayObject
		
		if Source.Class.ComponentClass.Type ~= Destination.Class.ComponentClass.Type then
			const ArrayStoreExceptionClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.ArrayStoreException")
			if Throwable then
				Frame.Exception = Throwable
				return
			end
			assert(ArrayStoreExceptionClass)
			ExceptionClass = ArrayStoreExceptionClass
			ExceptionMessage = `component type mismatch. dest component ({JVM.ClassFileNameToBinaryName(Destination.Class.ComponentClass.File.ThisClass.Name.Value)}) is type "{Destination.Class.ComponentClass.Type}", while src component ({JVM.ClassFileNameToBinaryName(Source.Class.ComponentClass.File.ThisClass.Name.Value)}) is type "{Source.Class.ComponentClass.Type}"`
		end
		
		if not ExceptionClass then
			const SourceBadBounds = SourcePos < 0 or (SourcePos + Length) > Source.ElementCapacity
			const DestBadBounds = DestPos < 0 or (DestPos + Length) > Destination.ElementCapacity
			if SourceBadBounds or DestBadBounds or Length < 0 then
				const IndexOutOfBoundsExceptionClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.IndexOutOfBoundsException")
				if Throwable then
					Frame.Exception = Throwable
					return
				end
				assert(IndexOutOfBoundsExceptionClass)
				ExceptionClass = IndexOutOfBoundsExceptionClass
				if SourceBadBounds then
					ExceptionMessage = `src: 0 <= {SourcePos} <= {SourcePos + Length} < {Source.ElementCapacity}`
				elseif DestBadBounds then
					ExceptionMessage = `dest: 0 <= {DestPos} <= {DestPos + Length} < {Destination.ElementCapacity}`
				else
					ExceptionMessage = `length: 0 <= {Length}`
				end
			end
		end
		
		if not ExceptionClass then
			if Source.Class.ComponentClass.Type == "PRIMITIVE" then
				const Source = Source :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
				const Destination = Destination :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
				--[[
				byte to short, int, long, float, or double

				short to int, long, float, or double

				char to int, long, float, or double

				int to long, float, or double

				long to float or double

				float to double
				]]
				
				if Source.Class.ComponentClass == self.Class.JavaVirtualMachine.PrimitiveBYTE then
					error("Byte")
				elseif Source.Class.ComponentClass == self.Class.JavaVirtualMachine.PrimitiveSHORT then
					error("Short")
				elseif Source.Class.ComponentClass == self.Class.JavaVirtualMachine.PrimitiveCHAR then
					if Source.Class.ComponentClass == Destination.Class.ComponentClass then
						buffer.copy(Destination.Data, DestPos * 2, Source.Data, SourcePos * 2, Length * 2)
						return
					end
					error("Char")
				elseif Source.Class.ComponentClass == self.Class.JavaVirtualMachine.PrimitiveINT then
					error("Int")
				elseif Source.Class.ComponentClass == self.Class.JavaVirtualMachine.PrimitiveLONG then
					error("Long")
				elseif Source.Class.ComponentClass == self.Class.JavaVirtualMachine.PrimitiveFLOAT then
					error("Float")
				end
				error("No cast")
			else
				const Source = Source :: JVMTypes.JavaVirtualMachineArrayObjectTable
				const Destination = Destination :: JVMTypes.JavaVirtualMachineArrayObjectTable
				error("B")
			end
		end
	end
	
	assert(ExceptionClass)
	assert(ExceptionMessage)
	const Constructor, Throwable = ExceptionClass:GetMethodOrJVMError(Frame.Thread, "<init>", "(Ljava/lang/String;)V")
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(Constructor)
	const Message, Throwable = self.Class.JavaVirtualMachine:CreateString(Frame.Thread, ExceptionMessage :: string)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(Message)
	
	const NewThrowable = ExceptionClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(Constructor, { [0] = NewThrowable, [1] = Message })
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
end

const function identityHashCode(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const Address = string.sub(tostring(Frame.LocalVariables[0]), 10)
	const Lower = string.sub(Address, #Address - 8)
	Frame.Return = tonumber(Lower, 16)
end

return {
	["getStandardOutStream.()Ljava/io/PrintStream;"] = getStandardOutStream,
	["getStandardErrStream.()Ljava/io/PrintStream;"] = getStandardErrStream,
	["arraycopy.(Ljava/lang/Object;ILjava/lang/Object;II)V"] = arraycopy,
	["identityHashCode.(Ljava/lang/Object;)I"] = identityHashCode
}