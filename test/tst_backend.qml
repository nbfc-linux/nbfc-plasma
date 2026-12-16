import QtTest
import org.nbfc.plasma

TestCase {
    name: "BackendTest"

    property var client: null

    function initTestCase() {
        client = Qt.createQmlObject('import org.nbfc.plasma; NbfcClient {}', this)
        verify(client !== null, "NbfcClient could not be created")
    }

    function test_refresh_parses_fans() {
        client.refresh()

        compare(client.fans.length, 2)

        compare(client.fans[0].RequestedSpeed, 42)
        compare(client.fans[0].AutoMode, false)
        compare(client.fans[1].RequestedSpeed, 100)
        compare(client.fans[1].AutoMode, true)
    }

    function test_set_fan_speed_sends_protocol() {
        // Checked synchronously against test/requests.log by run_test.sh.
        client.setFanSpeed(1, -1)
        client.setFanSpeed(0, 55)
    }
}