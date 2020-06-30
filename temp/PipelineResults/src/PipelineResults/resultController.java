package PipelineResults;

import javafx.beans.property.*;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.scene.control.*;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.text.DecimalFormat;
import java.util.Collection;
import java.util.stream.Collectors;

import static java.lang.Integer.parseInt;

public class resultController {
    public TableView<loadData> bacTable;
    public TableColumn<loadData, Number> bacHits;
    public TableColumn<loadData, Number> bacQ;
    public TableColumn<loadData, String> bacOrg;
    public TableView<loadData> virTable;
    public TableColumn<loadData, Number> virHits;
    public TableColumn<loadData, Number> virQ;
    public TableColumn<loadData, String> virOrg;
    public TableView<loadData> topTable;
    public TableColumn<loadData, Number> topHits;
    public TableColumn<loadData, Number> topQ;
    public TableColumn<loadData, String> topOrg;


    public void onBacTab(){
        /*
        * Methode om de tabel te vullen met de bacteriedata.
        * De ingevoerde file wordt per regel ingelezen door door de readAllLines.
        * Door .stream() wordt er een collectie van elke regel gemaakt, met .map()
        * worden alle regels op dezelfde manier gesplit op de komma en door de loadData
        * klasse gehaald. Door de LoadData klasse worden de regels omgezet tot een dataformaat
        * wat kan worden gebruikt om in de tabel te laden en te sorteren in de tabel.
        * Hierna wordt alles in de tabel gezet.
        */

        if (Main.parameters[1].equals("-sb")){
            System.out.println("No bacterial file given; skip filling table.");
        } else {
            Collection<loadData> bacList = null;
            try {
                bacList = Files.readAllLines(new File(Main.parameters[1]).toPath())
                        .stream()
                        .map(line -> {
                            String[] details = line.split(",");
                            loadData cd = new loadData();
                            cd.setHits(parseInt(details[0]));
                            cd.setQuant(Double.valueOf(details[0]));
                            cd.setOrganism(details[1]);
                            return cd;
                        })
                        .collect(Collectors.toList());
            } catch (IOException e) {
                e.printStackTrace();
            }

            ObservableList<loadData> details = FXCollections.observableArrayList(bacList);

            bacHits.setCellValueFactory(data -> data.getValue().hitsProperty());
            bacOrg.setCellValueFactory(data -> data.getValue().organismProperty());
            bacQ.setCellValueFactory(data -> data.getValue().quantProperty());

            bacTable.setItems(details);
        }
    }

    public void onVirTab(){
         /*
        * Methode om de tabel te vullen met de virale data.
        * De ingevoerde file wordt per regel ingelezen door door de readAllLines.
        * Door .stream() wordt er een collectie van elke regel gemaakt, met .map()
        * worden alle regels op dezelfde manier gesplit op de komma en door de loadData
        * klasse gehaald. Door de LoadData klasse worden de regels omgezet tot een dataformaat
        * wat kan worden gebruikt om in de tabel te laden en te sorteren in de tabel.
        * Hierna wordt alles in de tabel gezet.
        */

        if (Main.parameters[2].equals("-sv")){
            System.out.println("No viral file given; skip filling table.");
        } else {
            Collection<loadData> virList = null;
            try {
                virList = Files.readAllLines(new File(Main.parameters[2]).toPath())
                        .stream()
                        .map(line -> {
                            String[] details = line.split(",");
                            loadData cd = new loadData();
                            cd.setHits(parseInt(details[0]));
                            cd.setQuant(Double.valueOf(details[0]));
                            cd.setOrganism(details[1]);
                            return cd;
                        })
                        .collect(Collectors.toList());
            } catch (IOException e) {
                e.printStackTrace();
            }

            ObservableList<loadData> details = FXCollections.observableArrayList(virList);

            virHits.setCellValueFactory(data -> data.getValue().hitsProperty());
            virOrg.setCellValueFactory(data -> data.getValue().organismProperty());
            virQ.setCellValueFactory(data -> data.getValue().quantProperty());

            virTable.setItems(details);
        }
    }

    public void onTopTab(){
         /*
        * Methode om de tabel te vullen met de top 20 data.
        * De ingevoerde file wordt per regel ingelezen door door de readAllLines.
        * Door .stream() wordt er een collectie van elke regel gemaakt, met .map()
        * worden alle regels op dezelfde manier gesplit op de komma en door de loadData
        * klasse gehaald. Door de LoadData klasse worden de regels omgezet tot een dataformaat
        * wat kan worden gebruikt om in de tabel te laden en te sorteren in de tabel.
        * Hierna wordt alles in de tabel gezet.
        */

        if (Main.parameters[3].equals("-st")){
            System.out.println("No top 20 viral file given; skip filling table.");
        } else {
            Collection<loadData> topList = null;
            try {
                topList = Files.readAllLines(new File(Main.parameters[3]).toPath())
                        .stream()
                        .map(line -> {
                            String[] details = line.split(",");
                            loadData cd = new loadData();
                            cd.setHits(parseInt(details[0]));
                            cd.setQuant(Double.valueOf(details[0]));
                            cd.setOrganism(details[1]);
                            return cd;
                        })
                        .collect(Collectors.toList());
            } catch (IOException e) {
                e.printStackTrace();
            }

            ObservableList<loadData> details = FXCollections.observableArrayList(topList);

            topHits.setCellValueFactory(data -> data.getValue().hitsProperty());
            topOrg.setCellValueFactory(data -> data.getValue().organismProperty());
            topQ.setCellValueFactory(data -> data.getValue().quantProperty());

            topTable.setItems(details);
        }
    }

    private class loadData {
        IntegerProperty hits = new SimpleIntegerProperty();
        StringProperty organism = new SimpleStringProperty();
        DoubleProperty quantification = new SimpleDoubleProperty();

        public final IntegerProperty hitsProperty() {
            return this.hits;
        }

        public final void setHits(final java.lang.Integer hits) {
            this.hitsProperty().setValue(hits);
        }

        public final DoubleProperty quantProperty(){
            return this.quantification;
        }

        public final void setQuant(final Double quantification){
            /*
            3000000 vervangen door totaal aantal lines in file, wc -l in terminal.
            10000 vervangen, overleggen met wouter.
            System.out.println(quantification);
            */
            Integer totLength = parseInt(Main.parameters[0]);
            Double calc = ((quantification/totLength)*1000);
            this.quantProperty().setValue(Math.round(calc));
        }

        public final StringProperty organismProperty() {
            return this.organism;
        }

        public final void setOrganism(final java.lang.String organism) {
            this.organismProperty().set(organism);
        }

    }

}

