#!/bin/python
import re

infile = open("data/viral.1.genomic.gbff","r")
outfile = open("data/organismLookupTable","w")

#Als readPhy waar is dan wordt de fylogenie uit genbank file
#naar de tabel geschreven.
readPhy = False

for line in infile:
	if "REFERENCE" in line: #Deze lijn staat direct na de fylogenie dus schrijven van fylogenie stopt.
		readPhy = False
	elif "LOCUS" in line: #In deze lijn staat de ncbi accession code.
		a = re.search('LOCUS[ ]+(\S*).*',line)
		outfile.write("\n"+a.group(1)+"\t")	
	elif "ORGANISM" in line: #In deze lijn staat de naam van het organisme.
		a = re.search("ORGANISM[ ]+(.*)",line)
		outfile.write(a.group(1)+"\t")
		readPhy = True #Na deze lijn komt de fylogenie dus schrijven van fylogenie begint.
	elif readPhy:
		outfile.write(line.rstrip("\n").lstrip(" ")+" ")



infile.close()
outfile.close()
