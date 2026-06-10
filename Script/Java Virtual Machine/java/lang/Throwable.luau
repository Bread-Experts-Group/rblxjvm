--!strict
const JVM = require(script.Parent.Parent.Parent.Parent["Java Virtual Machine"])
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])
const Types = require(script.Parent.Parent.Parent.Parent.Types)

const function GetStackTrace(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame): (JVMTypes.JavaVirtualMachineArrayObject?, JVMTypes.JavaVirtualMachineObject?)
	const StackTraceElementClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.StackTraceElement")
	if Throwable then
		Frame.Exception = Throwable
	end
	assert(StackTraceElementClass)
	const StackTrace: { JVMTypes.JavaVirtualMachineObject } = {}
	const FrameCount = #Frame.Thread.Frames
	for I, Frame in Frame.Thread.Frames do
		if I == #Frame.Thread.Frames then
			break
		end
		const NewTrace = StackTraceElementClass:NewObjectUninitialized()
		local SourceFileAttribute: Types.SourceFileAttribute
		for _, Attribute in Frame.Method.Class.File.Attributes do
			if Attribute.Name.Value == "SourceFile" then
				SourceFileAttribute = Attribute :: Types.SourceFileAttribute
			end
		end
		local Line = -1
		if Frame.Kind == "JVM" then
			const Frame = Frame :: JVMTypes.JavaVirtualMachineThreadFrameJVM
			local LineNumberTableAttribute: Types.LineNumberTableAttribute
			for _, Attribute in Frame.Code.Attributes do
				if Attribute.Name.Value == "LineNumberTable" then
					LineNumberTableAttribute = Attribute :: Types.LineNumberTableAttribute
				end
			end
			if LineNumberTableAttribute then
				const BCI = Frame.BCI
				local Distance = math.huge
				for _, Entry in LineNumberTableAttribute.LineNumberTable do
					if BCI - Entry.StartPC < Distance then
						Distance = BCI - Entry.StartPC
						if Distance < 0 then
							break
						end
						Line = Entry.LineNumber
					end
				end
			end
		else
			Line = -2
		end
		const ClassNameString, Throwable = self.Class.JavaVirtualMachine:CreateString(
			Frame.Thread,
			JVM.ClassFileNameToBinaryName(Frame.Method.Class.File.ThisClass.Name.Value)
		)
		if Throwable then
			return nil, Throwable
		end
		assert(ClassNameString)
		const MethodNameString, Throwable = self.Class.JavaVirtualMachine:CreateString(
			Frame.Thread,
			Frame.Method.File.Name.Value
		)
		if Throwable then
			return nil, Throwable
		end
		assert(MethodNameString)
		local SourceFileString: JVMTypes.JavaVirtualMachineObject = JVM.NULL
		if SourceFileAttribute then
			const NewSourceFileString, Throwable = self.Class.JavaVirtualMachine:CreateString(
				Frame.Thread,
				SourceFileAttribute.SourceFile.Value
			)
			if Throwable then
				return nil, Throwable
			end
			assert(NewSourceFileString)
			SourceFileString = NewSourceFileString
		end
		
		table.insert(
			Frame.Thread.Frames,
			Frame.Thread:CreateFrame(
				StackTraceElementClass:GetMethod(
					"<init>",
					"(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;I)V"
				) or error("***"),
				{
					[0] = NewTrace,
					[1] = ClassNameString,
					[2] = MethodNameString,
					[3] = SourceFileString,
					[4] = Line
				}
			)
		)
		const Exec = Frame.Thread:Execute()
		if Exec.Exception then
			return nil, Exec.Exception
		end
		StackTrace[FrameCount - I - 1] = NewTrace
	end
	const ReturnArray = StackTraceElementClass:CreateArray(Frame.Thread, #Frame.Thread.Frames - 1) :: JVMTypes.JavaVirtualMachineArrayObjectTable
	ReturnArray.Data = StackTrace
	return ReturnArray, nil
end

const function getStackTraceInternal(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return, Frame.Exception = GetStackTrace(self, Frame)
end

return {
	GetStackTrace = GetStackTrace,
	["getStackTraceInternal.()[Ljava/lang/StackTraceElement;"] = getStackTraceInternal
}