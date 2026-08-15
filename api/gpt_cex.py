from openai import OpenAI

client = OpenAI()

verilog_code = "";

#with open("../rtl/cexs/bitwidth-cex1-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex2-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex3-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex4-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex5-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex6-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex7-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex8-noheader.v", "r") as f: verilog_code = f.read()
#with open("../rtl/cexs/bitwidth-cex9-noheader.v", "r") as f: verilog_code = f.read()
with open("../rtl/cexs/bitwidth-cex10-noheader.v", "r") as f: verilog_code = f.read()


prompt = f"""
Context: you will receive a Verilog file as input. The file may contain multiple modules that constitute the same design. You should analyze it as a modern ASIC logic synthesis tool would. You should then report back the number of flip-flops that will be inferred after the design is synthesized. Report back a single number for the flip-flop count.

```verilog
{verilog_code}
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
