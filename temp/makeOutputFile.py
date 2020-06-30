#!/bin/python
import json
import re

def main():
	infile = open("tmp/outSorted","r")

	virusData = list()
	currentVirus = ""

	for line in infile:
		lastVirus = currentVirus
		currentVirus = line.split("\t")[1]

		if lastVirus != currentVirus and lastVirus != "":
			dumpVirus(virusData)
			virusData = list()
		
		#if (len(virusData) < 10):
		virusData.append(line.rstrip("\n"))	

	dumpVirus(virusData)


def dumpVirus(virusData):
	virusInfo = list()
	accession = virusData[0].split("\t")[1]
	virusInfo.append(accession)
	virusInfo.append(searchTable(accession,1))
	taxonomy = searchTable(accession,2)

	a = re.search('\S*viridae',taxonomy)
	
	virusInfo.append(a.group(0))
	virusInfo.append(taxonomy)

	print(json.dumps([virusInfo,virusData]))

def searchTable(accession, column):
	infile = open("databases/viral/organismLookupTable")
	
	for line in infile:
		if line.split("\t")[0] == accession:
			return line.split("\t")[column].rstrip("\n")
	return ""


if __name__ == "__main__":
    main()
