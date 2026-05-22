import warnings
warnings.filterwarnings("ignore")
import sys
import os

sys.stdout.reconfigure(encoding='utf-8')

from markitdown import MarkItDown

if len(sys.argv) < 2:
    sys.exit(1)

try:
    md = MarkItDown()
    result = md.convert(sys.argv[1])
    print(result.text_content)
except Exception as e:
    sys.stderr.write(str(e) + "\n")
    sys.exit(1)
