package PipelineResults;

import com.sun.org.apache.xpath.internal.operations.Bool;
import javafx.scene.control.*;
import javafx.scene.layout.HBox;
import javafx.stage.FileChooser;
import javafx.stage.Stage;

import java.io.File;

public class Controller {

    public TextField forwardPath;
    public TextField reversePath;
    public TextField mailInput;
    public TextField jobnameInput;
    public CheckBox nanoData;
    public HBox revHbox;
    public Label forReads;
    public Boolean optionFast = true;
    public Boolean optionNano = false;
    public String forwardString;
    public String reverseString;
    public String pipeExecution;
    public String mailAdress;
    public String jobName;

    public void onReadForward() {
        /*Methode om de filechooser voor de forward files te launchen.
        Hier kan er een forward illumina file of nanopore file ingeladen worden.
        forwardString krijgt de naam van het gekozen bestand in de filechooser.
        */
        FileChooser fileChooser = new FileChooser();
        fileChooser.setTitle("Open Resource File");
        File file = fileChooser.showOpenDialog(new Stage());
        forwardString = String.valueOf(file);
        if (forwardString == "null") {
            forwardString = null;
        }
        forwardPath.setText(forwardString);
    }

    public void onReadReverse() {
        /*Methode om de filechooser voor de reverse files te launchen.
        Hier kan er een forward illumina file of nanopore file ingeladen worden.
        reverseString krijgt de naam van het gekozen bestand in de filechooser.
        */
        FileChooser fileChooser = new FileChooser();
        fileChooser.setTitle("Open Resource File");
        File file = fileChooser.showOpenDialog(new Stage());
        reverseString = String.valueOf(file);
        if (reverseString == "null") {
            reverseString = null;
        }
        reversePath.setText(reverseString);
    }

    public void onFastOption() {
        optionFast = true;
    }

    public void onFullOption() {
        optionFast = false;
    }

    public void onNanoporeData(){
        /*
        * Methode om de nanopore optie aan te zetten.
        * Wanneer de optie is aangklikt wordt de variabele optionNano op true gezet.
        * De box en textbox die bij de reverse reads horen worden uitgezet/verstopt.
        * Wanneer de optie uitgezet wordt, komen de textfield en box voor reverse weer tevoorschijn.
        * De optionNano wordt weer op false gezet.
        */
        if (nanoData.isSelected()){
            revHbox.setVisible(false);
            reversePath.setVisible(false);
            optionNano = true;
            forReads.setText("Nanopore reads:");
        } else if (!nanoData.isSelected()){
            revHbox.setVisible(true);
            reversePath.setVisible(true);
            optionNano = false;
            forReads.setText("Forward reads:");
        }
    }

    public void onGoButton() {
        /*
        * Methode om het argument mee te geven aan het proces van de terminal.
        */
        if (optionNano == true && optionFast == true) {
            pipeExecution = "qsub ./NGSViralPipeline.sh -st -sa -pd -n pipes -f1 " + forwardString;
            pipelineProcess();
        }
        else if (optionNano == true && optionFast == false) {
            pipeExecution = "qsub ./NGSViralPipeline.sh -st -pd -n pipes -f1 " + forwardString;
            pipelineProcess();
        }
        else if (optionNano == false &&optionFast == true) {
            pipeExecution = "qsub ./NGSViralPipeline.sh -sa -st -n pipes -f1 " + forwardString + " " + "-f2 " + reverseString;
            pipelineProcess();
        }
        else if (optionNano == false &&optionFast == false){
            pipeExecution = "qsub ./NGSViralPipeline.sh -n pipes -f1 " + forwardString + " " + "-f2 " + reverseString;
            pipelineProcess();
        }
    }


    public void pipelineProcess() {
        /*
        * Methode om het commando in de terminal te laden en uit te voeren.
        */
        Process exCommand;
        Alert alert = new Alert(Alert.AlertType.ERROR);
        alert.setTitle("GO Viral Launcher");
        alert.setHeaderText(null);
        //mailInput.textProperty().addListener((observable, oldvalue, mailAdress) -> {});
        //jobnameInput.textProperty().addListener((observable, oldvalue, jobName) -> {});

        if (forwardString != null && reverseString != null) {
            try {
                System.out.println(pipeExecution);
                exCommand = Runtime.getRuntime().exec(pipeExecution);
                exCommand.waitFor();
                exCommand.destroy();
            } catch (Exception e) {
                System.out.println("Something is wrong");
            }

        } else if(nanoData.isSelected() && forwardString != null && reverseString == null) {
            try {
                System.out.println(pipeExecution);
                exCommand = Runtime.getRuntime().exec(pipeExecution);
                exCommand.waitFor();
                exCommand.destroy();
            } catch (Exception e) {
                System.out.println("Help");
            }
        } else {
            alert.setContentText("Please choose two files containing paired-end reads or one nanopore file.");
            alert.showAndWait();
        }

    }
 }
