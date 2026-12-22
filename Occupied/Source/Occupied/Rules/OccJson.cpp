#include "Rules/OccJson.h"

#include <cmath>
#include <cstdlib>

namespace OccRules
{
	class FJsonReader
	{
	public:
		FJsonReader(const std::string& InText, std::string& InError) : Text(InText), Error(InError) {}

		bool ReadDocument(FJson& Out)
		{
			// Windows editors like to add a byte order mark.
			if (Text.compare(0, 3, "\xEF\xBB\xBF") == 0)
			{
				Pos = 3;
			}
			if (!ReadValue(Out, 0))
			{
				return false;
			}
			SkipSpace();
			return Pos == Text.size() || Fail("unexpected text after the end");
		}

	private:
		static constexpr int MaxDepth = 64;

		const std::string& Text;
		std::string& Error;
		size_t Pos = 0;

		bool Fail(const std::string& Message)
		{
			size_t Line = 1;
			for (size_t Index = 0; Index < Pos && Index < Text.size(); ++Index)
			{
				Line += Text[Index] == '\n' ? 1u : 0u;
			}
			Error = "line " + std::to_string(Line) + ": " + Message;
			return false;
		}

		char Peek() const { return Pos < Text.size() ? Text[Pos] : '\0'; }

		void SkipSpace()
		{
			while (Pos < Text.size() && (Text[Pos] == ' ' || Text[Pos] == '\t' || Text[Pos] == '\r' || Text[Pos] == '\n'))
			{
				++Pos;
			}
		}

		bool TakeWord(const char* Word)
		{
			const std::string Wanted(Word);
			if (Text.compare(Pos, Wanted.size(), Wanted) != 0)
			{
				return false;
			}
			Pos += Wanted.size();
			return true;
		}

		bool ReadValue(FJson& Out, int Depth)
		{
			if (Depth > MaxDepth)
			{
				return Fail("nested too deeply");
			}
			SkipSpace();
			const char Next = Peek();
			if (Next == '{')
			{
				return ReadObject(Out, Depth);
			}
			if (Next == '[')
			{
				return ReadArray(Out, Depth);
			}
			if (Next == '"')
			{
				Out.Type = FJson::EKind::String;
				return ReadString(Out.String);
			}
			if (Next == '-' || (Next >= '0' && Next <= '9'))
			{
				return ReadNumber(Out);
			}
			if (TakeWord("true"))
			{
				Out.Type = FJson::EKind::Bool;
				Out.Flag = true;
				return true;
			}
			if (TakeWord("false"))
			{
				Out.Type = FJson::EKind::Bool;
				return true;
			}
			if (TakeWord("null"))
			{
				return true;
			}
			return Fail(Pos >= Text.size() ? "the file ends too early" : "expected a value");
		}

		bool ReadObject(FJson& Out, int Depth)
		{
			Out.Type = FJson::EKind::Object;
			++Pos;
			SkipSpace();
			if (Peek() == '}')
			{
				++Pos;
				return true;
			}
			while (true)
			{
				SkipSpace();
				if (Peek() != '"')
				{
					return Fail("expected a field name in quotes");
				}
				std::string Key;
				if (!ReadString(Key))
				{
					return false;
				}
				if (Out.Has(Key.c_str()))
				{
					return Fail("the field \"" + Key + "\" appears twice");
				}
				SkipSpace();
				if (Peek() != ':')
				{
					return Fail("expected ':' after \"" + Key + "\"");
				}
				++Pos;
				FJson Value;
				if (!ReadValue(Value, Depth + 1))
				{
					return false;
				}
				Out.Object.emplace_back(std::move(Key), std::move(Value));
				SkipSpace();
				const char Next = Peek();
				if (Next != ',' && Next != '}')
				{
					return Fail("expected ',' or '}'");
				}
				++Pos;
				if (Next == '}')
				{
					return true;
				}
			}
		}

		bool ReadArray(FJson& Out, int Depth)
		{
			Out.Type = FJson::EKind::Array;
			++Pos;
			SkipSpace();
			if (Peek() == ']')
			{
				++Pos;
				return true;
			}
			while (true)
			{
				FJson Value;
				if (!ReadValue(Value, Depth + 1))
				{
					return false;
				}
				Out.Array.push_back(std::move(Value));
				SkipSpace();
				const char Next = Peek();
				if (Next != ',' && Next != ']')
				{
					return Fail("expected ',' or ']'");
				}
				++Pos;
				if (Next == ']')
				{
					return true;
				}
			}
		}

		bool ReadNumber(FJson& Out)
		{
			const size_t Start = Pos;
			while (Pos < Text.size() && std::string("+-.eE0123456789").find(Text[Pos]) != std::string::npos)
			{
				++Pos;
			}
			const std::string Token = Text.substr(Start, Pos - Start);
			char* End = nullptr;
			Out.Type = FJson::EKind::Number;
			Out.Number = std::strtod(Token.c_str(), &End);
			if (End != Token.c_str() + Token.size() || !std::isfinite(Out.Number))
			{
				Pos = Start;
				return Fail("\"" + Token + "\" is not a number");
			}
			return true;
		}

		bool ReadHex(unsigned& Out)
		{
			Out = 0;
			for (int Count = 0; Count < 4; ++Count, ++Pos)
			{
				const char Digit = Peek();
				unsigned Value = 0;
				if (Digit >= '0' && Digit <= '9') { Value = static_cast<unsigned>(Digit - '0'); }
				else if (Digit >= 'a' && Digit <= 'f') { Value = static_cast<unsigned>(Digit - 'a') + 10u; }
				else if (Digit >= 'A' && Digit <= 'F') { Value = static_cast<unsigned>(Digit - 'A') + 10u; }
				else { return Fail("bad \\u escape"); }
				Out = Out * 16u + Value;
			}
			return true;
		}

		static void AppendUtf8(std::string& Out, unsigned Code)
		{
			const auto Push = [&Out](unsigned Byte) { Out.push_back(static_cast<char>(static_cast<unsigned char>(Byte))); };
			if (Code < 0x80u)
			{
				Push(Code);
			}
			else if (Code < 0x800u)
			{
				Push(0xC0u | (Code >> 6));
				Push(0x80u | (Code & 0x3Fu));
			}
			else if (Code < 0x10000u)
			{
				Push(0xE0u | (Code >> 12));
				Push(0x80u | ((Code >> 6) & 0x3Fu));
				Push(0x80u | (Code & 0x3Fu));
			}
			else
			{
				Push(0xF0u | (Code >> 18));
				Push(0x80u | ((Code >> 12) & 0x3Fu));
				Push(0x80u | ((Code >> 6) & 0x3Fu));
				Push(0x80u | (Code & 0x3Fu));
			}
		}

		bool ReadString(std::string& Out)
		{
			++Pos;
			while (Pos < Text.size())
			{
				const char Next = Text[Pos++];
				if (Next == '"')
				{
					return true;
				}
				if (static_cast<unsigned char>(Next) < 0x20)
				{
					--Pos;
					return Fail("a line break or tab inside quotes");
				}
				if (Next != '\\')
				{
					Out.push_back(Next);
					continue;
				}
				const char Escape = Peek();
				++Pos;
				switch (Escape)
				{
				case '"': Out.push_back('"'); break;
				case '\\': Out.push_back('\\'); break;
				case '/': Out.push_back('/'); break;
				case 'b': Out.push_back('\b'); break;
				case 'f': Out.push_back('\f'); break;
				case 'n': Out.push_back('\n'); break;
				case 'r': Out.push_back('\r'); break;
				case 't': Out.push_back('\t'); break;
				case 'u':
				{
					unsigned Code = 0;
					if (!ReadHex(Code))
					{
						return false;
					}
					if (Code >= 0xD800u && Code <= 0xDBFFu)
					{
						unsigned Low = 0;
						if (!TakeWord("\\u") || !ReadHex(Low) || Low < 0xDC00u || Low > 0xDFFFu)
						{
							return Fail("bad \\u escape");
						}
						Code = 0x10000u + ((Code - 0xD800u) << 10) + (Low - 0xDC00u);
					}
					else if (Code >= 0xDC00u && Code <= 0xDFFFu)
					{
						return Fail("bad \\u escape");
					}
					AppendUtf8(Out, Code);
					break;
				}
				default:
					return Fail("unknown escape in quotes");
				}
			}
			return Fail("a quote is never closed");
		}
	};

	bool FJson::Parse(const std::string& Text, FJson& Out, std::string& Error)
	{
		Out = FJson();
		Error.clear();
		FJsonReader Reader(Text, Error);
		return Reader.ReadDocument(Out);
	}

	const FJson& FJson::operator[](const char* Key) const
	{
		static const FJson Missing;
		for (const std::pair<std::string, FJson>& Field : Object)
		{
			if (Field.first == Key)
			{
				return Field.second;
			}
		}
		return Missing;
	}

	bool FJson::Has(const char* Key) const
	{
		for (const std::pair<std::string, FJson>& Field : Object)
		{
			if (Field.first == Key)
			{
				return true;
			}
		}
		return false;
	}
}
