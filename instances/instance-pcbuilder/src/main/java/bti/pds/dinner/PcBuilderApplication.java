package bti.pds.dinner;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableAsync
@EnableScheduling
public class PcBuilderApplication {

    static void main(String[] args) {
        SpringApplication.run(PcBuilderApplication.class, args);
    }

}
