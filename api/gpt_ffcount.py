from openai import OpenAI

client = OpenAI()

verilog_code = "";
vhdl_code = "";

#with open("../rtl/crypto/aes1.v", "r") as f: verilog_code = f.read()
#with open("../rtl/crypto/aes2.v", "r") as f: verilog_code = f.read()
#with open("../rtl/crypto/keccak1.sv", "r") as f: verilog_code = f.read()
#with open("../rtl/crypto/keccak2.sv", "r") as f: verilog_code = f.read()

#with open("../rtl/crypto/rsa1.sv", "r") as f: verilog_code = f.read()
#with open("../rtl/crypto/rsa1.vhd", "r") as f: vhdl_code = f.read()

#with open("../rtl/crypto/rsa2.v", "r") as f: verilog_code = f.read()
#with open("../rtl/crypto/sha256.v", "r") as f: verilog_code = f.read()
with open("../rtl/crypto/sha256.vhd", "r") as f: verilog_code = f.read()

prompt = f"""
Context: you will receive one Hardware Description Language (HDL) file as input. The file may contain multiple modules/components that together constitute a single design. You should analyze the file as a modern ASIC logic synthesis tool would. You should then report back the number of flip-flops that will be clock gated after the entire design is synthesized. Also report the total number flip-flops that will be inferred after synthesis.

```hdl code
{verilog_code}
"""

prompt2 = f"""
Context: you will receive two Hardware Description Language (HDL) files as input. The files may contain multiple modules/components that together constitute a single design. You should analyze the design as a modern ASIC logic synthesis tool would. You should then report back the number of flip-flops that will be clock gated after the entire design is synthesized. Also report the total number flip-flops that will be inferred after synthesis.

=== FILE 1 ===
{verilog_code}
=== END FILE 1 ===

=== FILE 2 ===
{vhdl_code}
=== END FILE 2 ===
"""

print(prompt)
print("###########################################")

response = client.responses.create(
#    model="gpt-5.4-mini",
    model="gpt-5.6-sol",
     input=prompt
)


print(response.output_text)
usage = response.usage
print("Input:", usage.input_tokens)
print("Cached input:", usage.input_tokens_details.cached_tokens)
print("Output:", usage.output_tokens)
print("Reasoning:", usage.output_tokens_details.reasoning_tokens)
print("Total:", usage.total_tokens)
