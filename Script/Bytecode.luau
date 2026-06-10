--!strict
const Types = require(script.Parent.Types)
const BytecodeTypes = require(script.Parent["Bytecode Types"])
const BufferReader = require(script.Parent["Buffer Reader"])

const bipush = 0x10

const iload = 0x15
const lload = 0x16
const fload = 0x17
const dload = 0x18
const aload = 0x19

const istore = 0x36
const lstore = 0x37
const fstore = 0x38
const dstore = 0x39
const astore = 0x3A

const Mnemonics: { BytecodeTypes.InstructionDetail } = {
	[0x00] = { Mnemonic = "nop", OperandKind = "READ", Operands = {} },
	[0x01] = { Mnemonic = "aconst_null", OperandKind = "READ", Operands = {} },
	[0x02] = { Mnemonic = "iconst_m1", OperandKind = "REINTERPRET", Reinterpret = { As = bipush, Operands = { -1 } } },
	[0x03] = { Mnemonic = "iconst_0", OperandKind = "REINTERPRET", Reinterpret = { As = bipush, Operands = { 0 } } },
	[0x04] = { Mnemonic = "iconst_1", OperandKind = "REINTERPRET", Reinterpret = { As = bipush, Operands = { 1 } } },
	[0x05] = { Mnemonic = "iconst_2", OperandKind = "REINTERPRET", Reinterpret = { As = bipush, Operands = { 2 } } },
	[0x06] = { Mnemonic = "iconst_3", OperandKind = "REINTERPRET", Reinterpret = { As = bipush, Operands = { 3 } } },
	[0x07] = { Mnemonic = "iconst_4", OperandKind = "REINTERPRET", Reinterpret = { As = bipush, Operands = { 4 } } },
	[0x08] = { Mnemonic = "iconst_5", OperandKind = "REINTERPRET", Reinterpret = { As = bipush, Operands = { 5 } } },
	[0x09] = { Mnemonic = "lconst_0", OperandKind = "READ", Operands = {} },
	[0x0A] = { Mnemonic = "lconst_1", OperandKind = "READ", Operands = {} },
	[0x0B] = { Mnemonic = "fconst_0", OperandKind = "READ", Operands = {} },
	[0x0C] = { Mnemonic = "fconst_1", OperandKind = "READ", Operands = {} },
	[0x0D] = { Mnemonic = "fconst_2", OperandKind = "READ", Operands = {} },
	[0x0E] = { Mnemonic = "dconst_0", OperandKind = "READ", Operands = {} },
	[0x0F] = { Mnemonic = "dconst_1", OperandKind = "READ", Operands = {} },
	[bipush] = { Mnemonic = "bipush", OperandKind = "READ", Operands = { "I8" } },
	[0x11] = { Mnemonic = "sipush", OperandKind = "READ", Operands = { "I16" } },
	[0x12] = { Mnemonic = "ldc", OperandKind = "READ", Operands = { "U8" } },
	[0x13] = { Mnemonic = "ldc_w", OperandKind = "READ", Operands = { "U16" } },
	[0x14] = { Mnemonic = "ldc2_w", OperandKind = "READ", Operands = { "U16" } },
	[iload] = { Mnemonic = "iload", OperandKind = "READ", Operands = { "U8" } },
	[lload] = { Mnemonic = "lload", OperandKind = "READ", Operands = { "U8" } },
	[fload] = { Mnemonic = "fload", OperandKind = "READ", Operands = { "U8" } },
	[dload] = { Mnemonic = "dload", OperandKind = "READ", Operands = { "U8" } },
	[aload] = { Mnemonic = "aload", OperandKind = "READ", Operands = { "U8" } },
	[0x1A] = { Mnemonic = "iload_0", OperandKind = "REINTERPRET", Reinterpret = { As = iload, Operands = { 0 } } },
	[0x1B] = { Mnemonic = "iload_1", OperandKind = "REINTERPRET", Reinterpret = { As = iload, Operands = { 1 } } },
	[0x1C] = { Mnemonic = "iload_2", OperandKind = "REINTERPRET", Reinterpret = { As = iload, Operands = { 2 } } },
	[0x1D] = { Mnemonic = "iload_3", OperandKind = "REINTERPRET", Reinterpret = { As = iload, Operands = { 3 } } },
	[0x1E] = { Mnemonic = "lload_0", OperandKind = "REINTERPRET", Reinterpret = { As = lload, Operands = { 0 } } },
	[0x1F] = { Mnemonic = "lload_1", OperandKind = "REINTERPRET", Reinterpret = { As = lload, Operands = { 1 } } },
	[0x20] = { Mnemonic = "lload_2", OperandKind = "REINTERPRET", Reinterpret = { As = lload, Operands = { 2 } } },
	[0x21] = { Mnemonic = "lload_3", OperandKind = "REINTERPRET", Reinterpret = { As = lload, Operands = { 3 } } },
	[0x22] = { Mnemonic = "fload_0", OperandKind = "REINTERPRET", Reinterpret = { As = fload, Operands = { 0 } } },
	[0x23] = { Mnemonic = "fload_1", OperandKind = "REINTERPRET", Reinterpret = { As = fload, Operands = { 1 } } },
	[0x24] = { Mnemonic = "fload_2", OperandKind = "REINTERPRET", Reinterpret = { As = fload, Operands = { 2 } } },
	[0x25] = { Mnemonic = "fload_3", OperandKind = "REINTERPRET", Reinterpret = { As = fload, Operands = { 3 } } },
	[0x26] = { Mnemonic = "dload_0", OperandKind = "REINTERPRET", Reinterpret = { As = dload, Operands = { 0 } } },
	[0x27] = { Mnemonic = "dload_1", OperandKind = "REINTERPRET", Reinterpret = { As = dload, Operands = { 1 } } },
	[0x28] = { Mnemonic = "dload_2", OperandKind = "REINTERPRET", Reinterpret = { As = dload, Operands = { 2 } } },
	[0x29] = { Mnemonic = "dload_3", OperandKind = "REINTERPRET", Reinterpret = { As = dload, Operands = { 3 } } },
	[0x2A] = { Mnemonic = "aload_0", OperandKind = "REINTERPRET", Reinterpret = { As = aload, Operands = { 0 } } },
	[0x2B] = { Mnemonic = "aload_1", OperandKind = "REINTERPRET", Reinterpret = { As = aload, Operands = { 1 } } },
	[0x2C] = { Mnemonic = "aload_2", OperandKind = "REINTERPRET", Reinterpret = { As = aload, Operands = { 2 } } },
	[0x2D] = { Mnemonic = "aload_3", OperandKind = "REINTERPRET", Reinterpret = { As = aload, Operands = { 3 } } },
	[0x2E] = { Mnemonic = "iaload", OperandKind = "READ", Operands = {} },
	[0x2F] = { Mnemonic = "laload", OperandKind = "READ", Operands = {} },
	[0x30] = { Mnemonic = "faload", OperandKind = "READ", Operands = {} },
	[0x31] = { Mnemonic = "daload", OperandKind = "READ", Operands = {} },
	[0x32] = { Mnemonic = "aaload", OperandKind = "READ", Operands = {} },
	[0x33] = { Mnemonic = "baload", OperandKind = "READ", Operands = {} },
	[0x34] = { Mnemonic = "caload", OperandKind = "READ", Operands = {} },
	[0x35] = { Mnemonic = "saload", OperandKind = "READ", Operands = {} },
	[istore] = { Mnemonic = "istore", OperandKind = "READ", Operands = { "U8" } },
	[lstore] = { Mnemonic = "lstore", OperandKind = "READ", Operands = { "U8" } },
	[fstore] = { Mnemonic = "fstore", OperandKind = "READ", Operands = { "U8" } },
	[dstore] = { Mnemonic = "dstore", OperandKind = "READ", Operands = { "U8" } },
	[astore] = { Mnemonic = "astore", OperandKind = "READ", Operands = { "U8" } },
	[0x3B] = { Mnemonic = "istore_0", OperandKind = "REINTERPRET", Reinterpret = { As = istore, Operands = { 0 } } },
	[0x3C] = { Mnemonic = "istore_1", OperandKind = "REINTERPRET", Reinterpret = { As = istore, Operands = { 1 } } },
	[0x3D] = { Mnemonic = "istore_2", OperandKind = "REINTERPRET", Reinterpret = { As = istore, Operands = { 2 } } },
	[0x3E] = { Mnemonic = "istore_3", OperandKind = "REINTERPRET", Reinterpret = { As = istore, Operands = { 3 } } },
	[0x3F] = { Mnemonic = "lstore_0", OperandKind = "REINTERPRET", Reinterpret = { As = lstore, Operands = { 0 } } },
	[0x40] = { Mnemonic = "lstore_1", OperandKind = "REINTERPRET", Reinterpret = { As = lstore, Operands = { 1 } } },
	[0x41] = { Mnemonic = "lstore_2", OperandKind = "REINTERPRET", Reinterpret = { As = lstore, Operands = { 2 } } },
	[0x42] = { Mnemonic = "lstore_3", OperandKind = "REINTERPRET", Reinterpret = { As = lstore, Operands = { 3 } } },
	[0x43] = { Mnemonic = "fstore_0", OperandKind = "REINTERPRET", Reinterpret = { As = fstore, Operands = { 0 } } },
	[0x44] = { Mnemonic = "fstore_1", OperandKind = "REINTERPRET", Reinterpret = { As = fstore, Operands = { 1 } } },
	[0x45] = { Mnemonic = "fstore_2", OperandKind = "REINTERPRET", Reinterpret = { As = fstore, Operands = { 2 } } },
	[0x46] = { Mnemonic = "fstore_3", OperandKind = "REINTERPRET", Reinterpret = { As = fstore, Operands = { 3 } } },
	[0x47] = { Mnemonic = "dstore_0", OperandKind = "REINTERPRET", Reinterpret = { As = dstore, Operands = { 0 } } },
	[0x48] = { Mnemonic = "dstore_1", OperandKind = "REINTERPRET", Reinterpret = { As = dstore, Operands = { 1 } } },
	[0x49] = { Mnemonic = "dstore_2", OperandKind = "REINTERPRET", Reinterpret = { As = dstore, Operands = { 2 } } },
	[0x4A] = { Mnemonic = "dstore_3", OperandKind = "REINTERPRET", Reinterpret = { As = dstore, Operands = { 3 } } },
	[0x4B] = { Mnemonic = "astore_0", OperandKind = "REINTERPRET", Reinterpret = { As = astore, Operands = { 0 } } },
	[0x4C] = { Mnemonic = "astore_1", OperandKind = "REINTERPRET", Reinterpret = { As = astore, Operands = { 1 } } },
	[0x4D] = { Mnemonic = "astore_2", OperandKind = "REINTERPRET", Reinterpret = { As = astore, Operands = { 2 } } },
	[0x4E] = { Mnemonic = "astore_3", OperandKind = "REINTERPRET", Reinterpret = { As = astore, Operands = { 3 } } },
	[0x4F] = { Mnemonic = "iastore", OperandKind = "READ", Operands = {} },
	[0x50] = { Mnemonic = "lastore", OperandKind = "READ", Operands = {} },
	[0x51] = { Mnemonic = "fastore", OperandKind = "READ", Operands = {} },
	[0x52] = { Mnemonic = "dastore", OperandKind = "READ", Operands = {} },
	[0x53] = { Mnemonic = "aastore", OperandKind = "READ", Operands = {} },
	[0x54] = { Mnemonic = "bastore", OperandKind = "READ", Operands = {} },
	[0x55] = { Mnemonic = "castore", OperandKind = "READ", Operands = {} },
	[0x56] = { Mnemonic = "sastore", OperandKind = "READ", Operands = {} },
	[0x57] = { Mnemonic = "pop", OperandKind = "READ", Operands = {} },
	[0x58] = { Mnemonic = "pop2", OperandKind = "READ", Operands = {} },
	[0x59] = { Mnemonic = "dup", OperandKind = "READ", Operands = {} },
	[0x5A] = { Mnemonic = "dup_x1", OperandKind = "READ", Operands = {} },
	[0x5B] = { Mnemonic = "dup_x2", OperandKind = "READ", Operands = {} },
	[0x5C] = { Mnemonic = "dup2", OperandKind = "READ", Operands = {} },
	[0x5D] = { Mnemonic = "dup2_x1", OperandKind = "READ", Operands = {} },
	[0x5E] = { Mnemonic = "dup2_x2", OperandKind = "READ", Operands = {} },
	[0x5F] = { Mnemonic = "swap", OperandKind = "READ", Operands = {} },
	[0x60] = { Mnemonic = "iadd", OperandKind = "READ", Operands = {} },
	[0x61] = { Mnemonic = "ladd", OperandKind = "READ", Operands = {} },
	[0x62] = { Mnemonic = "fadd", OperandKind = "READ", Operands = {} },
	[0x63] = { Mnemonic = "dadd", OperandKind = "READ", Operands = {} },
	[0x64] = { Mnemonic = "isub", OperandKind = "READ", Operands = {} },
	[0x65] = { Mnemonic = "lsub", OperandKind = "READ", Operands = {} },
	[0x66] = { Mnemonic = "fsub", OperandKind = "READ", Operands = {} },
	[0x67] = { Mnemonic = "dsub", OperandKind = "READ", Operands = {} },
	[0x68] = { Mnemonic = "imul", OperandKind = "READ", Operands = {} },
	[0x69] = { Mnemonic = "lmul", OperandKind = "READ", Operands = {} },
	[0x6A] = { Mnemonic = "fmul", OperandKind = "READ", Operands = {} },
	[0x6B] = { Mnemonic = "dmul", OperandKind = "READ", Operands = {} },
	[0x6C] = { Mnemonic = "idiv", OperandKind = "READ", Operands = {} },
	[0x6D] = { Mnemonic = "ldiv", OperandKind = "READ", Operands = {} },
	[0x6E] = { Mnemonic = "fdiv", OperandKind = "READ", Operands = {} },
	[0x6F] = { Mnemonic = "ddiv", OperandKind = "READ", Operands = {} },
	[0x70] = { Mnemonic = "irem", OperandKind = "READ", Operands = {} },
	[0x71] = { Mnemonic = "lrem", OperandKind = "READ", Operands = {} },
	[0x72] = { Mnemonic = "frem", OperandKind = "READ", Operands = {} },
	[0x73] = { Mnemonic = "drem", OperandKind = "READ", Operands = {} },
	[0x74] = { Mnemonic = "ineg", OperandKind = "READ", Operands = {} },
	[0x75] = { Mnemonic = "lneg", OperandKind = "READ", Operands = {} },
	[0x76] = { Mnemonic = "fneg", OperandKind = "READ", Operands = {} },
	[0x77] = { Mnemonic = "dneg", OperandKind = "READ", Operands = {} },
	[0x78] = { Mnemonic = "ishl", OperandKind = "READ", Operands = {} },
	[0x79] = { Mnemonic = "lshl", OperandKind = "READ", Operands = {} },
	[0x7A] = { Mnemonic = "ishr", OperandKind = "READ", Operands = {} },
	[0x7B] = { Mnemonic = "lshr", OperandKind = "READ", Operands = {} },
	[0x7C] = { Mnemonic = "iushr", OperandKind = "READ", Operands = {} },
	[0x7D] = { Mnemonic = "lushr", OperandKind = "READ", Operands = {} },
	[0x7E] = { Mnemonic = "iand", OperandKind = "READ", Operands = {} },
	[0x7F] = { Mnemonic = "land", OperandKind = "READ", Operands = {} },
	[0x80] = { Mnemonic = "ior", OperandKind = "READ", Operands = {} },
	[0x81] = { Mnemonic = "lor", OperandKind = "READ", Operands = {} },
	[0x82] = { Mnemonic = "ixor", OperandKind = "READ", Operands = {} },
	[0x83] = { Mnemonic = "lxor", OperandKind = "READ", Operands = {} },
	[0x84] = { Mnemonic = "iinc", OperandKind = "READ", Operands = { "U8", "I8" } },
	[0x85] = { Mnemonic = "i2l", OperandKind = "READ", Operands = {} },
	[0x86] = { Mnemonic = "i2f", OperandKind = "READ", Operands = {} },
	[0x87] = { Mnemonic = "i2d", OperandKind = "READ", Operands = {} },
	[0x88] = { Mnemonic = "l2i", OperandKind = "READ", Operands = {} },
	[0x89] = { Mnemonic = "l2f", OperandKind = "READ", Operands = {} },
	[0x8A] = { Mnemonic = "l2d", OperandKind = "READ", Operands = {} },
	[0x8B] = { Mnemonic = "f2i", OperandKind = "READ", Operands = {} },
	[0x8C] = { Mnemonic = "f2l", OperandKind = "READ", Operands = {} },
	[0x8D] = { Mnemonic = "f2d", OperandKind = "READ", Operands = {} },
	[0x8E] = { Mnemonic = "d2i", OperandKind = "READ", Operands = {} },
	[0x8F] = { Mnemonic = "d2l", OperandKind = "READ", Operands = {} },
	[0x90] = { Mnemonic = "d2f", OperandKind = "READ", Operands = {} },
	[0x91] = { Mnemonic = "i2b", OperandKind = "READ", Operands = {} },
	[0x92] = { Mnemonic = "i2c", OperandKind = "READ", Operands = {} },
	[0x93] = { Mnemonic = "i2s", OperandKind = "READ", Operands = {} },
	[0x94] = { Mnemonic = "lcmp", OperandKind = "READ", Operands = {} },
	[0x95] = { Mnemonic = "fcmpl", OperandKind = "READ", Operands = {} },
	[0x96] = { Mnemonic = "fcmpg", OperandKind = "READ", Operands = {} },
	[0x97] = { Mnemonic = "dcmpl", OperandKind = "READ", Operands = {} },
	[0x98] = { Mnemonic = "dcmpg", OperandKind = "READ", Operands = {} },
	[0x99] = { Mnemonic = "ifeq", OperandKind = "READ", Operands = { "I16" } },
	[0x9A] = { Mnemonic = "ifne", OperandKind = "READ", Operands = { "I16" } },
	[0x9B] = { Mnemonic = "iflt", OperandKind = "READ", Operands = { "I16" } },
	[0x9C] = { Mnemonic = "ifge", OperandKind = "READ", Operands = { "I16" } },
	[0x9D] = { Mnemonic = "ifgt", OperandKind = "READ", Operands = { "I16" } },
	[0x9E] = { Mnemonic = "ifle", OperandKind = "READ", Operands = { "I16" } },
	[0x9F] = { Mnemonic = "if_icmpeq", OperandKind = "READ", Operands = { "I16" } },
	[0xA0] = { Mnemonic = "if_icmpne", OperandKind = "READ", Operands = { "I16" } },
	[0xA1] = { Mnemonic = "if_icmplt", OperandKind = "READ", Operands = { "I16" } },
	[0xA2] = { Mnemonic = "if_icmpge", OperandKind = "READ", Operands = { "I16" } },
	[0xA3] = { Mnemonic = "if_icmpgt", OperandKind = "READ", Operands = { "I16" } },
	[0xA4] = { Mnemonic = "if_icmple", OperandKind = "READ", Operands = { "I16" } },
	[0xA5] = { Mnemonic = "if_acmpeq", OperandKind = "READ", Operands = { "I16" } },
	[0xA6] = { Mnemonic = "if_acmpne", OperandKind = "READ", Operands = { "I16" } },
	[0xA7] = { Mnemonic = "goto", OperandKind = "READ", Operands = { "I16" } },
	[0xA8] = { Mnemonic = "jsr", OperandKind = "READ", Operands = { "I16" } },
	[0xA9] = { Mnemonic = "ret", OperandKind = "READ", Operands = { "U8" } },
	[0xAA] = { Mnemonic = "tableswitch", OperandKind = "SPECIAL" },
	[0xAB] = { Mnemonic = "lookupswitch", OperandKind = "SPECIAL" },
	[0xAC] = { Mnemonic = "ireturn", OperandKind = "READ", Operands = {} },
	[0xAD] = { Mnemonic = "lreturn", OperandKind = "READ", Operands = {} },
	[0xAE] = { Mnemonic = "freturn", OperandKind = "READ", Operands = {} },
	[0xAF] = { Mnemonic = "dreturn", OperandKind = "READ", Operands = {} },
	[0xB0] = { Mnemonic = "areturn", OperandKind = "READ", Operands = {} },
	[0xB1] = { Mnemonic = "return", OperandKind = "READ", Operands = {} },
	[0xB2] = { Mnemonic = "getstatic", OperandKind = "READ", Operands = { "U16" } },
	[0xB3] = { Mnemonic = "putstatic", OperandKind = "READ", Operands = { "U16" } },
	[0xB4] = { Mnemonic = "getfield", OperandKind = "READ", Operands = { "U16" } },
	[0xB5] = { Mnemonic = "putfield", OperandKind = "READ", Operands = { "U16" } },
	[0xB6] = { Mnemonic = "invokevirtual", OperandKind = "READ", Operands = { "U16" } },
	[0xB7] = { Mnemonic = "invokespecial", OperandKind = "READ", Operands = { "U16" } },
	[0xB8] = { Mnemonic = "invokestatic", OperandKind = "READ", Operands = { "U16" } },
	[0xB9] = { Mnemonic = "invokeinterface", OperandKind = "READ", Operands = { "U16", "U8", "U8" } },
	[0xBA] = { Mnemonic = "invokedynamic", OperandKind = "READ", Operands = { "U16", "U16" } },
	[0xBB] = { Mnemonic = "new", OperandKind = "READ", Operands = { "U16" } },
	[0xBC] = { Mnemonic = "newarray", OperandKind = "READ", Operands = { "U8" } },
	[0xBD] = { Mnemonic = "anewarray", OperandKind = "READ", Operands = { "U16" } },
	[0xBE] = { Mnemonic = "arraylength", OperandKind = "READ", Operands = {} },
	[0xBF] = { Mnemonic = "athrow", OperandKind = "READ", Operands = {} },
	[0xC0] = { Mnemonic = "checkcast", OperandKind = "READ", Operands = { "U16" } },
	[0xC1] = { Mnemonic = "instanceof", OperandKind = "READ", Operands = { "U16" } },
	[0xC2] = { Mnemonic = "monitorenter", OperandKind = "READ", Operands = {} },
	[0xC3] = { Mnemonic = "monitorexit", OperandKind = "READ", Operands = {} },
	[0xC4] = { Mnemonic = "wide", OperandKind = "SPECIAL" },
	[0xC5] = { Mnemonic = "multianewarray", OperandKind = "READ", Operands = { "U16", "U8" } },
	[0xC6] = { Mnemonic = "ifnull", OperandKind = "READ", Operands = { "I16" } },
	[0xC7] = { Mnemonic = "ifnonnull", OperandKind = "READ", Operands = { "I16" } },
	[0xC8] = { Mnemonic = "goto_w", OperandKind = "READ", Operands = { "I32" } },
	[0xC9] = { Mnemonic = "jsr_w", OperandKind = "READ", Operands = { "I32" } }
}

const function Decode(Reader: BufferReader.BufferReader): BytecodeTypes.Instruction | BytecodeTypes.DecodingError
	const Opcode = Mnemonics[Reader:ReadFixed("U8")]
	if Opcode.OperandKind == "READ" and Opcode.Operands then
		const Operands = {}
		for I, Operand in Opcode.Operands do
			Operands[I] = Reader:ReadFixed(Operand)
		end
		return {
			SubjectKind = "Instruction",
			Opcode = Opcode,
			Operands = Operands
		}
	elseif Opcode.OperandKind == "REINTERPRET" and Opcode.Reinterpret then
		return {
			SubjectKind = "Instruction",
			Opcode = Mnemonics[Opcode.Reinterpret.As],
			Operands = Opcode.Reinterpret.Operands
		}
	elseif Opcode.Mnemonic == "lookupswitch" then
		const Remainder = Reader.Offset % 4
		if Remainder > 0 then
			Reader:Skip(4 - Remainder)
		end
		const Operands = { Reader:ReadFixed("I32") }
		for _ = 1, Reader:ReadFixed("U32") do
			table.insert(Operands, Reader:ReadFixed("I32"))
			table.insert(Operands, Reader:ReadFixed("I32"))
		end
		return {
			SubjectKind = "Instruction",
			Opcode = Opcode :: BytecodeTypes.InstructionDetail,
			Operands = Operands
		}
	elseif Opcode.Mnemonic == "tableswitch" then
		const Remainder = Reader.Offset % 4
		if Remainder > 0 then
			Reader:Skip(4 - Remainder)
		end
		const Default = Reader:ReadFixed("I32")
		const Low = Reader:ReadFixed("I32")
		const High = Reader:ReadFixed("I32")
		const Operands = { Default, Low, High }
		for _ = 1, (High - Low) + 1 do
			table.insert(Operands, Reader:ReadFixed("I32"))
		end
		return {
			SubjectKind = "Instruction",
			Opcode = Opcode,
			Operands = Operands
		}
	elseif Opcode.Mnemonic == "wide" then
		const Opcode = Mnemonics[Reader:ReadFixed("U8")]
		if Opcode.Mnemonic == "istore" or Opcode.Mnemonic == "iload" then
			return {
				SubjectKind = "Instruction",
				Opcode = Opcode,
				Operands = { Reader:ReadFixed("U16") }
			}
		else
			error(Opcode.Mnemonic)
		end
	else
		error("Impossible branch")
	end
end

return {
	Decode = Decode
}