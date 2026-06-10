--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent.Parent.Parent["Java Virtual Machine"])

const function invokeExact(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const MethodHandle = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineMethodHandle
	
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			MethodHandle.Class:GetMethod("type", "()Ljava/lang/invoke/MethodType;") or error("***"),
			{ [0] = MethodHandle }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	const MethodType = Exec.Return :: JVMTypes.JavaVirtualMachineObject
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			MethodType.Class:GetMethod("parameterArray", "()[Ljava/lang/Class;") or error("***"),
			{ [0] = MethodType }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	const ParameterTypes = Exec.Return :: JVMTypes.JavaVirtualMachineArrayObjectTable

	const Parameters: { JVMTypes.MethodTypes } = { }
	const InitialParameters = Frame.LocalVariables[1] :: JVMTypes.JavaVirtualMachineArrayObjectTable

	local Offset = 0
	for I = 0, ParameterTypes.ElementCapacity - 1 do
		const SourceParameter = InitialParameters.Data[I] :: JVMTypes.JavaVirtualMachineObject
		const DestinationParameterType = ParameterTypes.Data[I] :: JVMTypes.JavaVirtualMachineClassObject
		if SourceParameter.Class == DestinationParameterType.Represents or SourceParameter == JVM.NULL then
			Parameters[I + Offset] = SourceParameter
		else
			if DestinationParameterType.Represents == self.Class.JavaVirtualMachine.PrimitiveDOUBLE then
				const DoubleClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Double")
				if Throwable then
					Frame.Exception = Throwable
					return
				end
				if SourceParameter.Class == DoubleClass then
					Parameters[I + Offset] = SourceParameter:GetField("value", "D").Value
					Offset += 1
					continue
				end
			elseif DestinationParameterType.Represents == self.Class.JavaVirtualMachine.PrimitiveINT then
				const IntegerClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Integer")
				if Throwable then
					Frame.Exception = Throwable
					return
				end
				if SourceParameter.Class == IntegerClass then
					Parameters[I + Offset] = SourceParameter:GetField("value", "I").Value
					continue
				end
			end
			error(`Cannot cast {SourceParameter.Class.File.ThisClass.Name.Value} to {DestinationParameterType.Represents.File.ThisClass.Name.Value}`)
		end
	end

	MethodHandle.Invoke(Frame, Parameters)
end

return {
	["invokeExact.([Ljava/lang/Object;)Ljava/lang/Object;"] = invokeExact
}