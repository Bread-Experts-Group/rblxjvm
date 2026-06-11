--!strict
const Types = require(script.Parent.Parent.Parent.Parent.Parent["Types"])
const JVMTypes = require(script.Parent.Parent.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent.Parent.Parent["Java Virtual Machine"])

const function metafactory(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const InterfaceMethodName = Frame.LocalVariables[1] :: JVMTypes.JavaVirtualMachineObject
	const FactoryType = Frame.LocalVariables[2] :: JVMTypes.JavaVirtualMachineObject
	const InterfaceMethodType = Frame.LocalVariables[3] :: JVMTypes.JavaVirtualMachineObject
	const Implementation = Frame.LocalVariables[4] :: JVMTypes.JavaVirtualMachineObject
	const DynamicMethodType = Frame.LocalVariables[5] :: JVMTypes.JavaVirtualMachineObject
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(FactoryType.Class:GetMethod("parameterCount", "()I") or error("**"), { [0] = FactoryType })
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(FactoryType.Class:GetMethod("returnType", "()Ljava/lang/Class;") or error("**"), { [0] = FactoryType })
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	
	const FactoryTypeReturn = Exec.Return :: JVMTypes.JavaVirtualMachineClassObject
	const function InitPreLink(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
		table.insert(
			Frame.Thread.Frames,
			Frame.Thread:CreateFrame(
				(self.Class.Super :: JVMTypes.JavaVirtualMachineClass):GetMethod("<init>", "()V") or error("***"),
				{ [0] = Frame.LocalVariables[0] }
			)
		)
		const Exec = Frame.Thread:Execute()
		if Exec.Exception then
			Frame.Exception = Exec.Exception
		end
	end
	const function InvokePreLink(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
		const Lambda = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineLambdaObject
		const ObjectClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Object", self.Class.DefiningLoader)
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(ObjectClass)
		const Parameters = ObjectClass:CreateArray(Frame.Thread, #Lambda.ConstructedArguments + #self.Arguments) :: JVMTypes.JavaVirtualMachineArrayObjectTable
		for I = 1, #Lambda.ConstructedArguments do
			Parameters.Data[I - 1] = Lambda.ConstructedArguments[I]
		end
		for I = 1, #self.Arguments do
			Parameters.Data[I + #Lambda.ConstructedArguments - 1] = Frame.LocalVariables[I] :: JVMTypes.JavaVirtualMachineObject
		end
		table.insert(
			Frame.Thread.Frames,
			Frame.Thread:CreateFrame(
				Implementation.Class:GetMethod("invokeExact", "([Ljava/lang/Object;)Ljava/lang/Object;") or error("**"),
				{
					[0] = Implementation,
					[1] = Parameters
				}
			)
		)
		const Exec = Frame.Thread:Execute()
		if Exec.Exception then
			Frame.Exception = Exec.Exception
			return
		end

		const ImplementationType = Implementation:GetField("type", "Ljava/lang/invoke/MethodType;").Value :: JVMTypes.JavaVirtualMachineObject
		const ImplementationReturn = (ImplementationType:GetField("returnType", "Ljava/lang/Class;").Value :: JVMTypes.JavaVirtualMachineClassObject).Represents
		const Return = (DynamicMethodType:GetField("returnType", "Ljava/lang/Class;").Value :: JVMTypes.JavaVirtualMachineClassObject).Represents

		if ImplementationReturn ~= Return then
			if ImplementationReturn == self.Class.JavaVirtualMachine.PrimitiveDOUBLE then
				const DoubleClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Double")
				if Throwable then
					Frame.Exception = Throwable
					return
				end
				assert(DoubleClass)
				if Return == DoubleClass then
					table.insert(
						Frame.Thread.Frames,
						Frame.Thread:CreateFrame(
							DoubleClass:GetMethod("valueOf", "(D)Ljava/lang/Double;") or error("***"),
							{ [0] = Exec.Return :: JVMTypes.JavaVirtualMachineObject }
						)
					)
					const Exec = Frame.Thread:Execute()
					if Exec.Exception then
						Frame.Exception = Exec.Exception
						return
					end
					Frame.Return = Exec.Return
					return
				end
			elseif ImplementationReturn == self.Class.JavaVirtualMachine.PrimitiveINT then
				const IntegerClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.Integer")
				if Throwable then
					Frame.Exception = Throwable
					return
				end
				assert(IntegerClass)
				if Return == IntegerClass then
					table.insert(
						Frame.Thread.Frames,
						Frame.Thread:CreateFrame(
							IntegerClass:GetMethod("valueOf", "(I)Ljava/lang/Integer;") or error("***"),
							{ [0] = Exec.Return :: JVMTypes.JavaVirtualMachineObject }
						)
					)
					const Exec = Frame.Thread:Execute()
					if Exec.Exception then
						Frame.Exception = Exec.Exception
						return
					end
					Frame.Return = Exec.Return
					return
				end
			end
			error(`{ImplementationReturn.File.ThisClass.Name.Value} -> {Return.File.ThisClass.Name.Value}`)
		end
		Frame.Return = Exec.Return
	end

	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			InterfaceMethodType.Class:GetMethod("toMethodDescriptorString", "()Ljava/lang/String;") or error("***"),
			{ [0] = InterfaceMethodType }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	const StringData = (Exec.Return :: JVMTypes.JavaVirtualMachineObject):GetField("value", "[C").Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer

	const SkeletonClass, Throwable = self.Class.JavaVirtualMachine:DeriveClassSkeleton(
		Frame.Thread,
		Frame.Thread.JavaVirtualMachine:SkeletonClass(
			{
				SubjectKind = "ClassFile",
				Version = 0,
				ConstantPool = {},
				AccessFlags = {},
				ThisClass = { Tag = "CONSTANT_Class", Name = { Tag = "CONSTANT_Utf8", Value = "lambda class" } },
				SuperClass = { Tag = "CONSTANT_Class", Name = { Tag = "CONSTANT_Utf8", Value = "java/lang/Object" } } :: Types.ConstantPoolClassInfo,
				Interfaces = { FactoryTypeReturn.Represents.File.ThisClass },
				Fields = {},
				Methods = {
					{
						AccessFlags = { ACC_NATIVE = 0x0100, ACC_PRIVATE = 0x0002 },
						Name = { Tag = "CONSTANT_Utf8", Value = "<init>" },
						Descriptor = { Tag = "CONSTANT_Utf8", Value = "()V" },
						Attributes = {
							{
								Name = { Tag = "CONSTANT_Utf8", Value = "ECAMSNativePreLink" },
								PreLink = InitPreLink
							}
						}
					},
					{
						AccessFlags = { ACC_NATIVE = 0x0100 },
						Name = { Tag = "CONSTANT_Utf8", Value = "invoke" },
						Descriptor = { Tag = "CONSTANT_Utf8", Value = JVM.DecodeCharBuffer(StringData.Data) },
						Attributes = {
							{
								Name = { Tag = "CONSTANT_Utf8", Value = "ECAMSNativePreLink" },
								PreLink = InvokePreLink
							}
						}
					}
				},
				Attributes = {}
			}
		),
		self.Class.DefiningLoader
	)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(SkeletonClass)
	
	const MethodHandleClass, Throwable = self.Class.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.invoke.MethodHandle", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	if not MethodHandleClass then
		error("Impossible branch")
	end
	const MethodHandle = MethodHandleClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			MethodHandleClass:GetMethod("<init>", "(Ljava/lang/invoke/MethodType;)V") or error("***"),
			{ [0] = MethodHandle, [1] = FactoryType }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end

	const function Invoke(Frame: JVMTypes.JavaVirtualMachineThreadFrame, Parameters: { JVMTypes.JavaVirtualMachineObject })
		const NewObject = SkeletonClass:NewObjectUninitialized()
		table.insert(
			Frame.Thread.Frames,
			Frame.Thread:CreateFrame(SkeletonClass:GetMethod("<init>", "()V") or error("***"), { [0] = NewObject })
		)
		const Exec = Frame.Thread:Execute()
		if Exec.Exception then
			Frame.Exception = Exec.Exception
			return
		end
		const Copy: { JVMTypes.JavaVirtualMachineObject } = {}
		for I, V in Parameters do
			Copy[I + 1] = V
		end
		(NewObject :: JVMTypes.JavaVirtualMachineLambdaObject).ConstructedArguments = Copy
		Frame.Return = NewObject
	end

	const MethodHandle = MethodHandle :: JVMTypes.JavaVirtualMachineMethodHandle
	MethodHandle.Invoke = Invoke
	
	const ConstantCallSiteClass, Throwable = Frame.Thread.JavaVirtualMachine:GetClass(Frame.Thread, "java.lang.invoke.ConstantCallSite", self.Class.DefiningLoader)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	if not ConstantCallSiteClass then
		error("Impossible branch")
	end
	const ConstantCallSite = ConstantCallSiteClass:NewObjectUninitialized()
	table.insert(
		Frame.Thread.Frames,
		Frame.Thread:CreateFrame(
			ConstantCallSiteClass:GetMethod("<init>", "(Ljava/lang/invoke/MethodHandle;)V") or error("**"),
			{ [0] = ConstantCallSite, [1] = MethodHandle }
		)
	)
	const Exec = Frame.Thread:Execute()
	if Exec.Exception then
		Frame.Exception = Exec.Exception
		return
	end
	Frame.Return = ConstantCallSite	
end

return {
	["metafactory.(Ljava/lang/invoke/MethodHandles$Lookup;Ljava/lang/String;Ljava/lang/invoke/MethodType;Ljava/lang/invoke/MethodType;Ljava/lang/invoke/MethodHandle;Ljava/lang/invoke/MethodType;)Ljava/lang/invoke/CallSite;"] = metafactory
}