package com.neologiq.restohubbackend;

import org.springframework.boot.SpringApplication;

public class TestRestohubBackendApplication {

    public static void main(String[] args) {
        SpringApplication.from(RestohubBackendApplication::main).with(TestcontainersConfiguration.class).run(args);
    }

}
