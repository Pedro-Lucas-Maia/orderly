package bti.pds.dinner.store.domain;

import org.jspecify.annotations.NonNull;
import org.springframework.stereotype.Component;

import java.time.LocalTime;

@Component
public class PharmacyCapacityPolicy extends StoreCapacityPolicy {
    // Esses horários foram escolhidos somente por exemplo mesmo, talvez fique até melhor
    // colocá-los como configuráveis em outro lugar

    static final LocalTime PHARMACIST_RT_START = LocalTime.of(8, 0);
    static final LocalTime PHARMACIST_RT_END = LocalTime.of(20, 0);
    static final LocalTime SANITIZATION_START = LocalTime.of(12, 0);
    static final LocalTime SANITIZATION_END = LocalTime.of(13, 0);
    static final double SANITARY_SAFETY_MARGIN = 0.80;

    @Override
    protected boolean meetsOperationalRequirements(@NonNull Store store, @NonNull LocalTime currentTime) {
        boolean withinPharmacistShift =
                !currentTime.isBefore(PHARMACIST_RT_START) && currentTime.isBefore(PHARMACIST_RT_END);
        boolean outsideSanitizationWindow =
                currentTime.isBefore(SANITIZATION_START) || !currentTime.isBefore(SANITIZATION_END);

        return withinPharmacistShift && outsideSanitizationWindow;
    }

    @Override
    protected int calculateCurrentWorkload(int currentOrdersInProgress) {
        return currentOrdersInProgress;
    }

    @Override
    protected int calculateEffectiveCapacity(@NonNull Store store, @NonNull LocalTime currentTime) {
        int effectiveCapacity = (int) Math.floor(store.getMaxOrdersInProgress() * SANITARY_SAFETY_MARGIN);
        return Math.max(1, effectiveCapacity);
    }
}
