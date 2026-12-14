package bti.pds.dinner.store.domain;

import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.LocalTime;
import java.util.Objects;

@Component
public class PharmaCapacityPolicy extends StoreCapacityPolicy {

    private final LocalTime pharmacistRtStart;
    private final LocalTime pharmacistRtEnd;
    private final LocalTime sanitizationStart;
    private final LocalTime sanitizationEnd;
    private final double sanitarySafetyMargin;

    public PharmaCapacityPolicy() {
        this(
                LocalTime.of(8, 0),
                LocalTime.of(20, 0),
                LocalTime.of(12, 0),
                LocalTime.of(13, 0),
                0.80
        );
    }

    @Autowired
    public PharmaCapacityPolicy(
            @Value("${app.pharma.capacity.pharmacist-rt-start:08:00}") String pharmacistRtStart,
            @Value("${app.pharma.capacity.pharmacist-rt-end:20:00}") String pharmacistRtEnd,
            @Value("${app.pharma.capacity.sanitization-start:12:00}") String sanitizationStart,
            @Value("${app.pharma.capacity.sanitization-end:13:00}") String sanitizationEnd,
            @Value("${app.pharma.capacity.sanitary-safety-margin:0.80}") double sanitarySafetyMargin
    ) {
        this(
                LocalTime.parse(Objects.requireNonNull(pharmacistRtStart, "Pharmacist RT start is required")),
                LocalTime.parse(Objects.requireNonNull(pharmacistRtEnd, "Pharmacist RT end is required")),
                LocalTime.parse(Objects.requireNonNull(sanitizationStart, "Sanitization start is required")),
                LocalTime.parse(Objects.requireNonNull(sanitizationEnd, "Sanitization end is required")),
                sanitarySafetyMargin
        );
    }

    public PharmaCapacityPolicy(
            LocalTime pharmacistRtStart,
            LocalTime pharmacistRtEnd,
            LocalTime sanitizationStart,
            LocalTime sanitizationEnd,
            double sanitarySafetyMargin
    ) {
        this.pharmacistRtStart = Objects.requireNonNull(pharmacistRtStart, "Pharmacist RT start is required");
        this.pharmacistRtEnd = Objects.requireNonNull(pharmacistRtEnd, "Pharmacist RT end is required");
        this.sanitizationStart = Objects.requireNonNull(sanitizationStart, "Sanitization start is required");
        this.sanitizationEnd = Objects.requireNonNull(sanitizationEnd, "Sanitization end is required");
        if (!Double.isFinite(sanitarySafetyMargin) || sanitarySafetyMargin <= 0.0 || sanitarySafetyMargin > 1.0) {
            throw new IllegalArgumentException("Sanitary safety margin must be in (0.0, 1.0]");
        }
        this.sanitarySafetyMargin = sanitarySafetyMargin;
    }

    @Override
    protected boolean meetsOperationalRequirements(@NonNull Store store, @NonNull LocalTime currentTime) {
        boolean withinPharmacistShift =
                !currentTime.isBefore(pharmacistRtStart) && currentTime.isBefore(pharmacistRtEnd);
        boolean outsideSanitizationWindow =
                currentTime.isBefore(sanitizationStart) || !currentTime.isBefore(sanitizationEnd);

        return withinPharmacistShift && outsideSanitizationWindow;
    }

    @Override
    protected int calculateCurrentWorkload(int currentOrdersInProgress) {
        return currentOrdersInProgress;
    }

    @Override
    protected int calculateEffectiveCapacity(@NonNull Store store, @NonNull LocalTime currentTime) {
        int effectiveCapacity = (int) Math.floor(store.getMaxOrdersInProgress() * sanitarySafetyMargin);
        return Math.max(1, effectiveCapacity);
    }
}
