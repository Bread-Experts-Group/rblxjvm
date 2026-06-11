--!strict
const JVMTypes = require(script.Parent.Parent.Parent.Parent["JVM Types"])
const JVM = require(script.Parent.Parent.Parent.Parent["Java Virtual Machine"])

const function forName(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const StringValue = (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineObject):GetField("value", "[C")
	const ClassLoader = Frame.LocalVariables[2] :: JVMTypes.JavaVirtualMachineObject
	const Class, Throwable = self.Class.JavaVirtualMachine:GetClass(
		Frame.Thread,
		JVM.DecodeCharBuffer((StringValue.Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer).Data),
		if ClassLoader == JVM.NULL then nil else ClassLoader
	)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(Class)
	if Frame.LocalVariables[1] ~= 0 then
		const Throwable = self.Class.JavaVirtualMachine:InitializeClass(Frame.Thread, Class)
		if Throwable then
			Frame.Exception = Throwable
			return
		end
	end
	const ClassObject, Throwable = self.Class.JavaVirtualMachine:GetClassObject(Frame.Thread, Class)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(ClassObject)
	Frame.Return = ClassObject
end

const function getName(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const Class = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineClassObject
	local String: string
	if Class.Represents.Type == "ARRAY" then
		const ArrayClass = Class.Represents :: JVMTypes.JavaVirtualMachineArrayClass
		const ComponentClassObject, Throwable = self.Class.JavaVirtualMachine:GetClassObject(Frame.Thread, ArrayClass.ComponentClass)
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(ComponentClassObject)
		const ComponentClassGetName, Throwable = ComponentClassObject.Class:GetMethodOrJVMError(Frame.Thread, "descriptorString", "()Ljava/lang/String;")
		if Throwable then
			Frame.Exception = Throwable
			return
		end
		assert(ComponentClassGetName)
		table.insert(
			Frame.Thread.Frames,
			Frame.Thread:CreateFrame(ComponentClassGetName, { [0] = ComponentClassObject })
		)
		const Exec = Frame.Thread:Execute()
		if Exec.Exception then
			Frame.Exception = Exec.Exception
			return
		end
		const CharArray = (Exec.Return :: JVMTypes.JavaVirtualMachineObject):GetField("value", "[C").Value :: JVMTypes.JavaVirtualMachineArrayObjectBuffer
		String = `[{string.gsub(JVM.DecodeCharBuffer(CharArray.Data), '/', '.')}`
	else
		String = JVM.ClassFileNameToBinaryName(Class.Represents.File.ThisClass.Name.Value)
	end
	
	const Name, Throwable = self.Class.JavaVirtualMachine:CreateString(Frame.Thread, String)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	Frame.Return = Name
end

const function isPrimitive(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = if (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineClassObject).Represents.Type == "PRIMITIVE" then 1 else 0
end

const function isArray(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = if (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineClassObject).Represents.Type == "ARRAY" then 1 else 0
end

const function isHidden(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	Frame.Return = 0
end

const function getModifiers(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	local Computed = 0
	for Flag, Set in (Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineClassObject).Represents.File.AccessFlags do
		if not Set then
			continue
		end
		local Bit: number = 0
		if Flag == "ACC_PUBLIC" then
			Bit = 0x0001
		elseif Flag == "ACC_FINAL" then
			Bit = 0x0010
		elseif Flag == "ACC_SUPER" then
			Bit = 0x0020
		elseif Flag == "ACC_INTERFACE" then
			Bit = 0x0200
		elseif Flag == "ACC_ABSTRACT" then
			Bit = 0x0400
		elseif Flag == "ACC_SYNTHETIC" then
			Bit = 0x1000
		elseif Flag == "ACC_ANNOTATION" then
			Bit = 0x2000
		elseif Flag == "ACC_ENUM" then
			Bit = 0x4000
		elseif Flag == "ACC_MODULE" then
			Bit = 0x8000
		end
		Computed = bit32.bor(Bit)
	end
	Frame.Return = Computed
end

const function getComponentType(self: JVMTypes.JavaVirtualMachineMethod, Frame: JVMTypes.JavaVirtualMachineThreadFrame)
	const Class = Frame.LocalVariables[0] :: JVMTypes.JavaVirtualMachineClassObject
	if Class.Represents.Type ~= "ARRAY" then
		Frame.Return = JVM.NULL
		return
	end
	const ArrayClass = Class.Represents :: JVMTypes.JavaVirtualMachineArrayClass
	const ComponentClassObject, Throwable = self.Class.JavaVirtualMachine:GetClassObject(Frame.Thread, ArrayClass.ComponentClass)
	if Throwable then
		Frame.Exception = Throwable
		return
	end
	assert(ComponentClassObject)
	Frame.Return = ComponentClassObject
end

return {
	["forName.(Ljava/lang/String;ZLjava/lang/ClassLoader;)Ljava/lang/Class;"] = forName,
	["getName.()Ljava/lang/String;"] = getName,
	["isPrimitive.()Z"] = isPrimitive,
	["isArray.()Z"] = isArray,
	["isHidden.()Z"] = isHidden,
	["getModifiers.()I"] = getModifiers,
	["getComponentType.()Ljava/lang/Class;"] = getComponentType
}