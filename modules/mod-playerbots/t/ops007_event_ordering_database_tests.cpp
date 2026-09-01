#include "Database/DatabaseEnv.h"
#include "Database/SqlOperations.h"

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <map>
#include <memory>
#include <mutex>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

namespace
{
using Clock = std::chrono::steady_clock;

int failures = 0;
#define CHECK(x) do { if (!(x)) { std::cerr << "FAIL " << __FILE__ << ':' << __LINE__ << " " #x "\n"; ++failures; } } while (0)

struct ConnectionState
{
    uint64 connectionId = 0;
    uint32 autocommit = 0;
    uint32 inTransaction = 0;
};

ConnectionState ReadConnectionState(SqlConnection* connection)
{
    ConnectionState state;
    std::unique_ptr<QueryResult> result(connection->Query(
        "SELECT CONNECTION_ID(), @@autocommit, @@in_transaction"));
    if (!result || result->GetRowCount() != 1)
        return state;
    Field* fields = result->Fetch();
    state.connectionId = fields[0].GetUInt64();
    state.autocommit = fields[1].GetUInt32();
    state.inTransaction = fields[2].GetUInt32();
    return state;
}

uint64 Scalar(Database& database, char const* sql)
{
    std::unique_ptr<QueryResult> result(database.Query(sql));
    CHECK(result && result->GetRowCount() == 1);
    return result ? result->Fetch()[0].GetUInt64() : 0;
}

std::string ReadInnoDbStatus(Database& database)
{
    std::unique_ptr<QueryResult> result(database.Query("SHOW ENGINE INNODB STATUS"));
    CHECK(result && result->GetRowCount() == 1 && !result->Fetch()[2].IsNULL());
    return result ? result->Fetch()[2].GetCppString() : std::string();
}

struct ExecutionRecord
{
    std::string tag;
    std::string workerThread;
    ConnectionState before;
    ConnectionState after;
    uint64 executeOrder = 0;
    uint64 finishOrder = 0;
    bool succeeded = false;
};

struct ExecutionLog
{
    std::mutex mutex;
    std::condition_variable condition;
    std::vector<ExecutionRecord> deterministic;
    std::map<uint64, uint64> operationsByConnection;
    std::map<std::string, uint64> operationsByWorker;
    std::atomic<uint64> nextExecute{0};
    std::atomic<uint64> nextFinish{0};
    std::atomic<uint64> completed{0};
    std::atomic<uint64> failed{0};
};

struct Gate
{
    std::mutex mutex;
    std::condition_variable condition;
    bool claimed = false;
    bool released = false;
};

class ObservedSqlRequest final : public SqlOperation
{
public:
    ObservedSqlRequest(std::string sql, std::string tag, ExecutionLog& log,
        Gate* gate = nullptr, bool retainRecord = false)
        : sql_(std::move(sql)), tag_(std::move(tag)), log_(log), gate_(gate), retainRecord_(retainRecord)
    {
    }

    bool Execute(SqlConnection* connection) override
    {
        ExecutionRecord record;
        record.tag = tag_;
        record.before = ReadConnectionState(connection);
        std::ostringstream worker;
        worker << std::this_thread::get_id();
        record.workerThread = worker.str();

        if (gate_)
        {
            std::unique_lock<std::mutex> lock(gate_->mutex);
            gate_->claimed = true;
            gate_->condition.notify_all();
            gate_->condition.wait(lock, [&] { return gate_->released; });
        }

        record.executeOrder = ++log_.nextExecute;
        record.succeeded = connection->Execute(sql_.c_str());
        record.finishOrder = ++log_.nextFinish;
        record.after = ReadConnectionState(connection);

        {
            std::lock_guard<std::mutex> lock(log_.mutex);
            ++log_.operationsByConnection[record.before.connectionId];
            ++log_.operationsByWorker[record.workerThread];
            if (retainRecord_)
                log_.deterministic.push_back(record);
        }
        if (!record.succeeded)
            ++log_.failed;
        ++log_.completed;
        log_.condition.notify_all();
        return record.succeeded;
    }

private:
    std::string sql_;
    std::string tag_;
    ExecutionLog& log_;
    Gate* gate_;
    bool retainRecord_;
};

bool WaitForCompleted(ExecutionLog& log, uint64 expected, std::chrono::seconds timeout)
{
    std::unique_lock<std::mutex> lock(log.mutex);
    return log.condition.wait_for(lock, timeout, [&] { return log.completed.load() >= expected; });
}

bool WaitForClaimed(Gate& gate, std::chrono::seconds timeout)
{
    std::unique_lock<std::mutex> lock(gate.mutex);
    return gate.condition.wait_for(lock, timeout, [&] { return gate.claimed; });
}

void Release(Gate& gate)
{
    std::lock_guard<std::mutex> lock(gate.mutex);
    gate.released = true;
    gate.condition.notify_all();
}

std::vector<std::string> Split(std::string const& value, char separator)
{
    std::vector<std::string> parts;
    std::istringstream input(value);
    std::string part;
    while (std::getline(input, part, separator))
        parts.push_back(part);
    return parts;
}

bool ValidateDisposableTarget(std::string const& connectionString)
{
    std::vector<std::string> parts = Split(connectionString, ';');
    if (parts.size() != 5)
    {
        std::cerr << "TARGET_VALIDATION=REJECTED:CONNECTION_STRING_FIELD_COUNT\n";
        return false;
    }
    if (parts[0] != "127.0.0.1")
    {
        std::cerr << "TARGET_VALIDATION=REJECTED:HOST_MUST_BE_LOOPBACK\n";
        return false;
    }
    if (parts[1] == "3307")
    {
        std::cerr << "TARGET_VALIDATION=REJECTED:PRODUCTION_PORT_FORBIDDEN\n";
        return false;
    }
    if (parts[4] != "ops007_phase_a")
    {
        std::cerr << "TARGET_VALIDATION=REJECTED:DATABASE_NAME\n";
        return false;
    }
    std::cerr << "TARGET_VALIDATION=PASS\n";
    return true;
}

void CreateFixture(Database& database)
{
    CHECK(database.DirectExecute("DROP TABLE IF EXISTS `ai_playerbot_random_bots`"));
    CHECK(database.DirectExecute(
        "CREATE TABLE `ai_playerbot_random_bots` ("
        "`id` bigint(20) NOT NULL AUTO_INCREMENT,"
        "`owner` bigint(20) NOT NULL,"
        "`bot` bigint(20) NOT NULL,"
        "`time` bigint(20) NOT NULL,"
        "`validIn` bigint(20) DEFAULT NULL,"
        "`event` varchar(45) DEFAULT NULL,"
        "`value` bigint(20) DEFAULT NULL,"
        "`data` varchar(255) DEFAULT NULL,"
        "PRIMARY KEY (`id`),"
        "KEY `owner` (`owner`),"
        "KEY `bot` (`bot`),"
        "KEY `event` (`event`),"
        "KEY `idx_owner_bot_event` (`owner`,`bot`,`event`)"
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8mb3_general_ci"));
}

void PrintRecord(ExecutionRecord const& record)
{
    std::cout << "ORDER_RECORD"
        << "|tag=" << record.tag
        << "|worker=" << record.workerThread
        << "|connection_id=" << record.before.connectionId
        << "|execute_order=" << record.executeOrder
        << "|finish_order=" << record.finishOrder
        << "|before_autocommit=" << record.before.autocommit
        << "|before_in_transaction=" << record.before.inTransaction
        << "|after_autocommit=" << record.after.autocommit
        << "|after_in_transaction=" << record.after.inTransaction
        << "|success=" << (record.succeeded ? 1 : 0) << '\n';
}

bool RunDeterministicReordering(Database& queued, Database& observer)
{
    CHECK(observer.DirectExecute("DELETE FROM `ai_playerbot_random_bots`"));
    ExecutionLog log;
    Gate deleteGate;
    std::string const deleteSql =
        "DELETE FROM ai_playerbot_random_bots WHERE owner = 0 AND bot = '900001' AND event = 'ops007_order'";
    std::string const insertSql =
        "INSERT INTO ai_playerbot_random_bots (owner, bot, `time`, validIn, event, `value`) "
        "VALUES ('0', '900001', '1', '60', 'ops007_order', '1')";

    queued.AddToDelayQueue(new ObservedSqlRequest(deleteSql, "delete", log, &deleteGate, true));
    if (!WaitForClaimed(deleteGate, std::chrono::seconds(10)))
    {
        std::cerr << "ORDERING_REPRODUCTION=FAIL:DELETE_NOT_CLAIMED\n";
        Release(deleteGate);
        return false;
    }

    queued.AddToDelayQueue(new ObservedSqlRequest(insertSql, "insert", log, nullptr, true));
    bool insertFinishedFirst = WaitForCompleted(log, 1, std::chrono::seconds(10));
    Release(deleteGate);
    bool allFinished = WaitForCompleted(log, 2, std::chrono::seconds(10));
    if (!insertFinishedFirst || !allFinished)
    {
        std::cerr << "ORDERING_REPRODUCTION=FAIL:TIMEOUT\n";
        return false;
    }

    std::vector<ExecutionRecord> records;
    {
        std::lock_guard<std::mutex> lock(log.mutex);
        records = log.deterministic;
    }
    for (ExecutionRecord const& record : records)
        PrintRecord(record);

    uint64 rows = Scalar(observer,
        "SELECT COUNT(*) FROM `ai_playerbot_random_bots` WHERE `owner`=0 AND `bot`=900001 AND `event`='ops007_order'");
    bool distinctConnections = records.size() == 2 &&
        records[0].before.connectionId != records[1].before.connectionId;
    bool insertBeforeDelete = false;
    for (ExecutionRecord const& first : records)
        for (ExecutionRecord const& second : records)
            if (first.tag == "insert" && second.tag == "delete")
                insertBeforeDelete = first.executeOrder < second.executeOrder &&
                    first.finishOrder < second.finishOrder;
    bool transactionBoundaries = true;
    for (ExecutionRecord const& record : records)
        transactionBoundaries = transactionBoundaries && record.before.autocommit == 1 &&
            record.before.inTransaction == 0 && record.after.autocommit == 1 &&
            record.after.inTransaction == 0;

    bool proven = distinctConnections && insertBeforeDelete && transactionBoundaries && rows == 0;
    std::cout << "ORDERING_DISTINCT_CONNECTIONS=" << (distinctConnections ? "YES" : "NO") << '\n';
    std::cout << "ORDERING_TRANSACTION_BOUNDARIES_INDEPENDENT=" << (transactionBoundaries ? "YES" : "NO") << '\n';
    std::cout << "ORDERING_FINAL_ROW_COUNT=" << rows << '\n';
    std::cout << "ORDERING_REPRODUCED=" << (proven ? "YES" : "NO") << '\n';
    return proven;
}

void SeedContentionRows(Database& database, uint32 keys)
{
    CHECK(database.DirectExecute("DELETE FROM `ai_playerbot_random_bots`"));
    for (uint32 key = 0; key < keys; ++key)
    {
        CHECK(database.DirectPExecute(
            "INSERT INTO ai_playerbot_random_bots (owner, bot, `time`, validIn, event, `value`) "
            "VALUES ('0', '%u', '1', '60', 'ops007_contention', '1')",
            910000 + key));
    }
}

void PrintWorkerMap(ExecutionLog& log)
{
    std::lock_guard<std::mutex> lock(log.mutex);
    for (auto const& entry : log.operationsByConnection)
        std::cout << "CONNECTION_OPERATION_COUNT|connection_id=" << entry.first << "|count=" << entry.second << '\n';
    for (auto const& entry : log.operationsByWorker)
        std::cout << "WORKER_OPERATION_COUNT|worker=" << entry.first << "|count=" << entry.second << '\n';
}

bool RunContention(Database& queued, Database& observer)
{
    uint32 const keys = 32;
    uint32 const pairs = 4000;
    SeedContentionRows(observer, keys);
    uint64 deadlocksBefore = Scalar(observer,
        "SELECT VARIABLE_VALUE FROM information_schema.GLOBAL_STATUS WHERE VARIABLE_NAME='INNODB_DEADLOCKS'");
    ExecutionLog log;

    for (uint32 pair = 0; pair < pairs; ++pair)
    {
        uint32 bot = 910000 + (pair % keys);
        std::ostringstream deleteSql;
        deleteSql << "DELETE FROM ai_playerbot_random_bots WHERE owner = 0 AND bot = '"
            << bot << "' AND event = 'ops007_contention'";
        std::ostringstream insertSql;
        insertSql << "INSERT INTO ai_playerbot_random_bots (owner, bot, `time`, validIn, event, `value`) "
            "VALUES ('0', '" << bot << "', '" << (pair + 2)
            << "', '60', 'ops007_contention', '1')";
        queued.AddToDelayQueue(new ObservedSqlRequest(deleteSql.str(), "delete", log));
        queued.AddToDelayQueue(new ObservedSqlRequest(insertSql.str(), "insert", log));
    }

    uint64 expected = static_cast<uint64>(pairs) * 2;
    bool completed = WaitForCompleted(log, expected, std::chrono::seconds(120));
    uint64 deadlocksAfter = Scalar(observer,
        "SELECT VARIABLE_VALUE FROM information_schema.GLOBAL_STATUS WHERE VARIABLE_NAME='INNODB_DEADLOCKS'");
    uint64 rowCount = Scalar(observer,
        "SELECT COUNT(*) FROM `ai_playerbot_random_bots` WHERE `owner`=0 AND `event`='ops007_contention'");

    PrintWorkerMap(log);
    std::cout << "CONTENTION_PAIR_COUNT=" << pairs << '\n';
    std::cout << "CONTENTION_OPERATION_COUNT=" << expected << '\n';
    std::cout << "CONTENTION_COMPLETED=" << (completed ? "YES" : "NO") << '\n';
    std::cout << "CONTENTION_FAILED_OPERATION_COUNT=" << log.failed.load() << '\n';
    std::cout << "CONTENTION_FINAL_ROW_COUNT=" << rowCount << '\n';
    std::cout << "INNODB_DEADLOCKS_BEFORE=" << deadlocksBefore << '\n';
    std::cout << "INNODB_DEADLOCKS_AFTER=" << deadlocksAfter << '\n';
    std::cout << "DEADLOCK_REPRODUCED=" << (deadlocksAfter > deadlocksBefore ? "YES" : "NO") << '\n';

    std::string status = ReadInnoDbStatus(observer);
    std::string marker = "LATEST DETECTED DEADLOCK";
    std::string::size_type position = status.find(marker);
    if (position == std::string::npos)
        std::cout << "INNODB_DEADLOCK_DIAGNOSTIC=NONE\n";
    else
    {
        std::string excerpt = status.substr(position, 12000);
        std::cout << "INNODB_DEADLOCK_DIAGNOSTIC_BEGIN\n" << excerpt
            << "\nINNODB_DEADLOCK_DIAGNOSTIC_END\n";
    }
    return completed;
}

void Run(std::string const& connectionString)
{
    CHECK(ValidateDisposableTarget(connectionString));
    if (failures)
        return;

    DatabaseType observer;
    CHECK(observer.Initialize("ops007-observer", connectionString.c_str(), 1, 0));
    observer.ThreadStart();
    CreateFixture(observer);

    DatabaseType queued;
    CHECK(queued.Initialize("ops007-character-workers", connectionString.c_str(), 1, 4));
    queued.ThreadStart();
    queued.AllowAsyncTransactions();

    std::cout << "ASYNC_WORKER_COUNT=4\n";
    bool orderingProven = RunDeterministicReordering(queued, observer);
    bool contentionCompleted = RunContention(queued, observer);
    CHECK(orderingProven);
    CHECK(contentionCompleted);

    queued.ThreadEnd();
    queued.StopServer();
    observer.ThreadEnd();
    observer.StopServer();
}
}

#ifdef main
#undef main
#endif
int main(int argc, char** argv)
{
    if (argc != 2)
    {
        std::cerr << "usage: ops007_event_ordering_database_tests host;port;user;password;database\n";
        return EXIT_FAILURE;
    }
    Run(argv[1]);
    if (failures)
    {
        std::cerr << "OPS007_PHASE_A_RESULT=FAIL\n";
        return EXIT_FAILURE;
    }
    std::cout << "OPS007_PHASE_A_RESULT=PASS\n";
    return EXIT_SUCCESS;
}
