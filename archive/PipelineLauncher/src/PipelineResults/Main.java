package PipelineResults;

import javafx.application.Application;
import javafx.fxml.FXMLLoader;
import javafx.scene.Parent;
import javafx.scene.Scene;
import javafx.stage.Stage;

public class Main extends Application {

    @Override
    public void start(Stage primaryStage) throws Exception{
        Parent root = FXMLLoader.load(getClass().getResource("Start.fxml"));
        //Parent results = FXMLLoader.load(getClass().getResource("results.fxml"));
        primaryStage.setTitle("GoViral Pipeline Launcher");
        Scene scene = new Scene(root, 550, 400);
        //scene.getStylesheets().add("/home/lyra/Documents/Bship_goviral/NGSViralPipeline-master/PipelineResults/src/PipelineResults/goViral2.css");
        primaryStage.setScene(scene);
        primaryStage.setResizable(false);
        primaryStage.show();
    }

    public static void main(String[] args) {
        launch(args);
    }
}
