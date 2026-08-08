package PipelineResults;

import javafx.application.Application;
import javafx.fxml.FXMLLoader;
import javafx.scene.Parent;
import javafx.scene.Scene;
import javafx.stage.Stage;

public class Main extends Application {

    public static String[] parameters;

    @Override
    public void start(Stage primaryStage) throws Exception{
        Parent results = FXMLLoader.load(getClass().getResource("results.fxml"));
        primaryStage.setTitle("GoViral Pipeline Results");
        Scene scene = new Scene(results, 800, 400);
        primaryStage.setScene(scene);
        primaryStage.setResizable(false);
        primaryStage.show();
    }

    public static void main(String[] args) {
        parameters = args;
        launch(args);
    }
}
