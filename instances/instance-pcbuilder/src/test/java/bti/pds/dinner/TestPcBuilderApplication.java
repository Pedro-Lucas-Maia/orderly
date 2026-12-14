package bti.pds.dinner;

import org.springframework.boot.SpringApplication;

public class TestPcBuilderApplication {

    public static void main(String[] args) {
        SpringApplication.from(PcBuilderApplication::main).with(TestcontainersConfiguration.class).run(args);
    }

}
