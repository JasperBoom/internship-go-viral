#!/bin/bash
#$ -S /bin/bash
#$ -q all.q
#$ -N NGSViralPipeline
#$ -l h_vmem=2G
#$ -cwd
#$ -j Y
#$ -V
#$ -m e
#$ -pe BWA 8

# Hoofdscript voor het runnen van de pipeline. Vanuit dit script worden alle
# modules aangeroepen die bij deze pipeline horen.

# Vaste variabelen die meegegeven worden aan verschillende modules van de pipeline.
#declare -s fileName
#declare -s projectName

threads=8


#Als er geen argumenten worden meegegeven dan worden de mogeijke argumenten getoond.
if [ $# -eq 0 ]
then
	echo ""
	echo "-h, --h, -help, --help:		Geeft de handleiding van het startscript weer."
	echo ""
	echo "-n, --n, -name, --name:		Geeft de optie om een projectnaam mee te geven."
	echo "													Het meegeven van een projectnaam is verplicht."
	echo "-f:												Neemt het opgegeven bestand mee als input voor de pipeline."
fi

#set default values
poreData=0
skipTrim=0
skipAlign=0
skipBacterial=0
skipViral=0
skipResultUI=0
skipFastDetection=0
totLeng=0


#Alle argumenten worden gelezen.
while [[ $# -gt 0 ]]
do
	case $1 in
		-h|--h|-help|--help)
			echo ""
			echo "NGSViralPipeline script voor het identificeren van virussen."
			echo "Voeg argumenten toe aan startViralPipeline.sh voor het invoeren van"
			echo "fastq-bestanden."
			echo "Handleiding:"
			echo ""
			echo "-h, --h, -help, --help:		Geeft de handleiding van het startscript weer."
			echo ""
			echo "-n, --n, -name, --name:		Geeft de optie om een projectnaam mee te geven. Het meegeven van een projectnaam is verplicht."
			echo ""
			echo "-f:	Neemt het opgegeven bestand mee als input voor de pipeline."
			echo "Voorbeeld:"
			echo ""
			echo "bash startViralPipeline.sh -f input1.txt -n project"
			echo ""
			;;
		-n|--n|-name|--name)
			projectName="$2"
			shift
			;;
		-f1|--f1)
			inputFileName1="$2"
			shift
			;;
		-f2|--f2)
			inputFileName2="$2"
			shift
			;;
		-st|--st)
			skipTrim=1
			;;
		-sa|--sa)
			skipAlign=1
			;;
		-sb|--sb)
			skipBacterial=1
			;;
		-sv|--sv)
			skipViral=1
			;;
		-sfd|--sfd)
			skipFastDetection=1
			;;
		-pd|--pd)
			poreData=1
			;;
		-sr|--sr)
			skipResultUI=1
			;;

		*)
			echo "argument not recognised"
			;;
	esac
	shift
done

function viralblast {
	#Argument1: File with reads
	#Argument2: blast database
	#Argument3: Suffix

	#Detectie virussen
	totalsize=$(cat ${projectName}/TrimOutput.fasta | wc -l)
	dividesize=$(((($totalsize/$threads)/2)*2+2))

	#Blasten virussen
	split ${1} -l $dividesize ${projectName}/query

	for file in ${projectName}/query*
	do
		/usr/local/blast/current/c++/bin/blastn -db ${2} -query ${file} -outfmt 6 -evalue 1.00e-30 -out "${projectName}/out${file:$((${#file}-2))}" &
	done

	wait

	cat ${projectName}/out* > ${projectName}/ViralBlast${3}.txt

	#Sorting and counting organisms for summary
	cat ${projectName}/ViralBlast${3}.txt | awk '{print($2)}' | egrep -o "[[:alpha:]]+_[[:digit:]]+" | sort | uniq -c | sort -n -r > ${projectName}/hits${3}.txt

	#Adding organism names for summary
	while read s; do
		a=$(echo $s | awk '{print($2)}')
		b=$(cat databases/viral/organismLookupTable | egrep $a | awk -F "\t" '{print($2)}' )
		#c=$(echo $b | egrep -o "\S*viridae")
		#d=$(echo $b | awk -F "\t" '{print($1)}')
		echo -e "$s\t$b" >> $projectName/ViralBlastSummary${3}.txt
	done <${projectName}/hits${3}.txt

	#Sorting for complete output
	cat ${projectName}/ViralBlast${3}.txt | sort -k 2,2 > $projectName/ViralBlastSorted${3}.txt
}

mkdir ${projectName}

date

if [ ${poreData} -eq 1 ]
then
	echo "Executing pore data conversion"
	
	poretools fastq ${inputFileName1} > ${projectName}/TrimOutput01_paired.fq
else
	echo "Skipping pore data conversion"
fi

if [ ${poreData} -eq 1 ]
then
	echo "Nanopore data is used, no trimming required"

elif [ ${skipTrim} -eq 1 ]
then

	cat ${inputFileName1} > ${projectName}/TrimOutput01_paired.fq
        cat ${inputFileName2} > ${projectName}/TrimOutput02_paired.fq
else
	echo "Executing Trimming"

	#Voer het trimmen uit op de ingevoerde file
	java -jar /usr/local/Trimmomatic/Trimmomatic-0.32/trimmomatic-0.32.jar PE \
	-threads 8 \
	${inputFileName1} \
	${inputFileName2} \
	${projectName}/TrimOutput01_paired.fq \
	${projectName}/TrimOutput01_unpaired.fq \
	${projectName}/TrimOutput02_paired.fq \
	${projectName}/TrimOutput02_unpaired.fq \
	LEADING:3 \
	TRAILING:3 \
	SLIDINGWINDOW:4:15 \
	MINLEN:36

	# ILLUMINACLIP:TruSeq3-PE.fa:2:30:10 \
fi

date

if [ ${skipFastDetection} -eq 1 ]
then
	echo "Skipping fast detection"

elif [ ${poreData} -eq 1 ]
then
	echo "Executing fast detection on nanopore data"

	cat ${projectName}/TrimOutput01_paired.fq | sed -n '1~4s/^@/>/p;2~4p' > ${projectName}/TrimOutput.fasta

	viralblast ${projectName}/TrimOutput.fasta databases/viral/top20.fasta NoFilterTop20
	cat ${projectName}/ViralBlastSummaryNoFilterTop20.txt | awk '{print $1","$2,$3,$4,$5,$6,$7,$8,$9}' > topCountTable.txt	
	totLeng=$(cat ${projectName}/TrimOutput.fasta | wc -l)

else
	echo "Executing fast detection"

	cat ${projectName}/TrimOutput01_paired.fq ${projectName}/TrimOutput02_paired.fq | sed -n '1~4s/^@/>/p;2~4p' > ${projectName}/TrimOutput.fasta

	viralblast ${projectName}/TrimOutput.fasta databases/viral/top20.fasta NoFilterTop20
	cat ${projectName}/ViralBlastSummaryNoFilterTop20.txt | awk '{print $1","$2,$3,$4,$5,$6,$7,$8,$9}' > topCountTable.txt	
	totLeng=$(cat ${projectName}/TrimOutput.fasta | wc -l)

fi

date

if [ ${poreData} -eq 1 ] && [ ${skipAlign} -eq 1 ]
then
        echo "Skipping nanopore data alignment"
        sed -n '1~4s/^@/>/p;2~4p' ${projectName}/TrimOutput01_paired.fq > ${projectName}/TrimOutput.fasta

elif [ ${skipAlign} -eq 1 ]
then
	echo "Skipping alignment"

	#Zet FastQ om naar Fasta
	sed -n '1~4s/^@/>/p;2~4p' ${projectName}/TrimOutput01_paired.fq > ${projectName}/TrimOutput01_paired.fasta
	sed -n '1~4s/^@/>/p;2~4p' ${projectName}/TrimOutput02_paired.fq > ${projectName}/TrimOutput02_paired.fasta
	cat ${projectName}/TrimOutput01_paired.fasta ${projectName}/TrimOutput02_paired.fasta > ${projectName}/TrimOutput.fasta

elif [ ${poreData} -eq 1 ]
then
	echo "Executing alignment with nanopore data"
	
	bowtie2 --local -p 8 -x ./indexes/hg38 -1 ${projectName}/TrimOutput01_paired.fq -S ${projectName}/samfile.sam --un-conc ${projectName}/Unaligned.fq
	cat ${projectName}/Unaligned.1.fq > ${projectName}/Unaligned.fq
	sed -n '1~4s/^@/>/p;2~4p' ${projectName}/Unaligned.fq > ${projectName}/TrimOutput.fasta
	totLeng=$(cat ${projectName}/TrimOutput.fasta | wc -l)

else
	echo "Executing alignment"

	#Align tegen menselijk genoom
	bowtie2 --local -p 8 -x ./indexes/hg38 -1 ${projectName}/TrimOutput01_paired.fq -2 ${projectName}/TrimOutput02_paired.fq -S ${projectName}/samfile.sam --un-conc ${projectName}/Unaligned.fq
	cat ${projectName}/Unaligned.1.fq ${projectName}/Unaligned.2.fq > ${projectName}/Unaligned.fq
	sed -n '1~4s/^@/>/p;2~4p' ${projectName}/Unaligned.fq > ${projectName}/TrimOutput.fasta
	totLeng=$(cat ${projectName}/TrimOutput.fasta | wc -l)
fi

date

if [ ${skipBacterial} -eq 1 ]
then
	echo "Skipping bacterial detection"
else
	echo "Executing bacterial detection"

	#Blasten tegen Silva S16 DB -query, -db, -out aanpassen naar shark.
	/usr/local/blast/current/c++/bin/blastn -query ${projectName}/TrimOutput.fasta -db databases/bacterie/SILVA_128_SSURef_Nr99_tax_silva.fasta -out ${projectName}/BacterialBlast.txt -evalue 1.00e-30

	#Resultaten verwerken; '2nd_set_blast_1' veranderen naar -out van shark.
	cat ${projectName}/BacterialBlast.txt | egrep '>' | egrep 'Bacteria' | tr ';' ' ' | awk '{print $3, $4, $5, $6, $7, $8, $9}' | sort | uniq -c | sort -nr > ${projectName}/BactCount.txt
	cat ${projectName}/BactCount.txt | awk '{print $1","$2,$3,$4,$5,$6,$7,$8,$9}' > bacCountTable.txt
fi

date

if [ ${skipViral} -eq 1 ]
then
	echo "Skipping viral detection"
else
	echo "Executing viral detection"
	
	viralblast ${projectName}/TrimOutput.fasta databases/viral/viral.fasta FilterAll
	cat ${projectName}/ViralBlastSummaryFilterAll.txt | awk '{print $1","$2,$3,$4,$5,$6,$7,$8,$9}' > virCountTable.txt

fi

#LET OP!! Dit werkt op dit moment alleen voor de opties die in het beginscherm zijn aangegeven.
#Opties om de pipeline los via terminal te runnen zijn nog niet ingebouwd. Argumenten zijn '-sv' '-sb' '-st'
if [ ${skipResultUI} -eq 1 ]
then
	echo "Skipping UI result UI screen"
else
	java -jar PipelineResults.jar ${totLeng} "bacCountTable.txt" "virCountTable.txt" "topCountTable.txt"
fi	
date
