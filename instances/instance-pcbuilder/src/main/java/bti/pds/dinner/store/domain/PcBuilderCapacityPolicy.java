package bti.pds.dinner.store.domain;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.LocalTime;

@Component
public class PcBuilderCapacityPolicy extends StoreCapacityPolicy {

    private static final int CUTOFF_SECONDS = 120 * 60;
    private static final int SECONDS_PER_DAY = 24 * 60 * 60;

    private final int hoursPerMachine;
    private final int fullShiftHoursPerBench;

    public PcBuilderCapacityPolicy() {
        this(4, 8);
    }

    @Autowired
    public PcBuilderCapacityPolicy(
            @Value("${app.pcbuilder.capacity.hours-per-machine:4}") int hoursPerMachine,
            @Value("${app.pcbuilder.capacity.shift-hours-per-bench:8}") int fullShiftHoursPerBench
    ) {
        if (hoursPerMachine <= 0 || fullShiftHoursPerBench <= 0) {
            throw new IllegalArgumentException("Hours parameters must be positive");
        }
        this.hoursPerMachine = hoursPerMachine;
        this.fullShiftHoursPerBench = fullShiftHoursPerBench;
    }

    @Override
    protected int calculateCurrentWorkload(int currentOrdersInProgress) {
        return currentOrdersInProgress * hoursPerMachine;
    }

    @Override
    protected int calculateEffectiveCapacity(Store store, LocalTime currentTime) {
        LocalTime openingTime = store.getOpeningTime();
        LocalTime closingTime = store.getClosingTime();

        if (openingTime.equals(closingTime)) {
            return Math.max(1, store.getMaxOrdersInProgress() * fullShiftHoursPerBench);
        }

        int secondsUntilClosing = closingTime.toSecondOfDay() - currentTime.toSecondOfDay();
        if (secondsUntilClosing <= 0) {
            secondsUntilClosing += SECONDS_PER_DAY;
        }

        int hoursPerBench = secondsUntilClosing <= CUTOFF_SECONDS
                ? (fullShiftHoursPerBench / 2)
                : fullShiftHoursPerBench;

        return Math.max(1, store.getMaxOrdersInProgress() * hoursPerBench);
    }
}
