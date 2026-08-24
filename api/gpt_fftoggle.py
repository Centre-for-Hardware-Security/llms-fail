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
Context: you will receive one Hardware Description Language (HDL) file as input. The file may contain multiple modules/components that together constitute one single design. You should analyze the design as a modern ASIC logic synthesis tool would in order to generate a netlist. Assume that the inputs are random (50% chance of being 1) and have a 2% probability of toggling. Report back the average toggle rate of the flip-flops on this design. Also report the single flip-flop with the lowest toggle rate and the single flip-flop with the highest toggle rate. Use 4 decimal places. Treat the reset as a regular input. Assume the design contains no memories, only flip-flops.
=== FILE 1 ===
{verilog_code}
"""

prompt2 = f"""

Context: you will receive two Hardware Description Language (HDL) files as input. The files may contain multiple modules/components that together constitute one single design. You should analyze the design as a modern ASIC logic synthesis tool would in order to generate a netlist. Assume that the inputs are random (50% chance of being 1)and have a 2% probability of toggling. Report back the average toggle rate of the flip-flops on this design. Also report the single flip-flop with the lowest toggle rate and the single flip-flop with the highest toggle rate. Use 4 decimal places.  Treat the reset as a regular input. Assume the design contains no memories, only flip-flops.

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
