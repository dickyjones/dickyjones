// Small JSON reader. Plain C++ with no Unreal types, so the same code runs in the
// game and in the desktop tests. No exceptions: Unreal builds with them disabled.
#pragma once

#include <string>
#include <utility>
#include <vector>

namespace OccRules
{
	class FJson
	{
	public:
		enum class EKind { Null, Bool, Number, String, Array, Object };

		/** Reads Text into Out. On failure returns false and sets Error, with a line number. */
		static bool Parse(const std::string& Text, FJson& Out, std::string& Error);

		EKind Kind() const { return Type; }
		bool IsNumber() const { return Type == EKind::Number; }
		bool IsString() const { return Type == EKind::String; }
		bool IsArray() const { return Type == EKind::Array; }
		bool IsObject() const { return Type == EKind::Object; }

		double AsNumber(double Fallback = 0.0) const { return IsNumber() ? Number : Fallback; }
		bool AsBool(bool Fallback = false) const { return Type == EKind::Bool ? Flag : Fallback; }
		const std::string& AsString() const { return String; }
		const std::vector<FJson>& Items() const { return Array; }
		const std::vector<std::pair<std::string, FJson>>& Fields() const { return Object; }

		/** Returns the named field, or a null value if this is not an object or has no such field. */
		const FJson& operator[](const char* Key) const;
		bool Has(const char* Key) const;

	private:
		friend class FJsonReader;

		EKind Type = EKind::Null;
		bool Flag = false;
		double Number = 0.0;
		std::string String;
		std::vector<FJson> Array;
		std::vector<std::pair<std::string, FJson>> Object;
	};
}
