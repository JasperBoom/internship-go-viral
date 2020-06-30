#!/bin/bash

# Extra informatie:
# =======================
#
#
#


if [ "${1}" == "--h" ] || [ "${1}" == "--help" ] || [ "${1}" == "-h" ] || [ "${1}" == "-help" ]
then
	echo ""
	echo "startNGSViralPipeline Start voert een bestandscontrole uit voor de werkfolder voordat"
	echo "de pipeline wordt uitgevoerd. Vervolgens wordt NGSViralPipeline.sh aangeroepen."
	echo ""
	echo ""
	echo "Handleiding:"
	echo "Voor het starten van de pipeline hoeft men alleen startNGSViralPipeline.sh te starten."
	echo ""
	echo ""
	echo "Voorbeeld:"
	echo ""
	echo "bash startNGSViralPipeline.sh"
	echo ""

	exit
fi

echo ""
echo "De volgende bestanden staan in de werkfolder:"
echo ""
ls -l
echo ""

echo -n "Naam van bestand 1/2 van paired-end reads: "
read inputFileNameOne
echo -n "Naam van bestand 2/2 van paired-end reads: "
read inputFileNameTwo

if [[ ! -e "$inputFileNameOne" || ! -e "${inputFileNameTwo}" ]]
then
	echo "Een van de opgegeven bestanden bestaat niet."
	exit 1
fi

echo -n "Wat is de projectnaam? "
read projectName

if ! [[ $projectName =~ ^[a-zA-Z0-9]+$ ]]; then
	echo 'Only a-zA-Z0-9 characters are allowed'
	exit 1
fi


fileMissing=false

for pipelineFile in \
	NGSViralPipeline.sh

do
	if ! [ -f ${pipelineFile} ]
	then
		echo ${pipelineFile}" bestaat niet."
		fileMissing=true
	fi
done

if ${fileMissing}
then
	echo "Het startscript wordt onderbroken."

	exit
fi

qsub NGSViralPipeline.sh "-f1" "${inputFileNameOne}" "-f2" "${inputFileNameTwo}" "-n" "${projectName}"
