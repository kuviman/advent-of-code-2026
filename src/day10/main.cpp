#include <fstream>
#include <functional>
#include <iostream>
#include <map>
#include <optional>
#include <queue>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

bool part2 = false;

struct vec2 {
    int row, col;
};

bool operator<(const vec2& a, const vec2& b) {
    if (a.row != b.row) {
        return a.row < b.row;
    }
    return a.col < b.col;
}

typedef vector<vec2> vertex;

vector<string> section;

vertex go(vertex& v, int dx, int dy) {
    vertex result = vector<vec2>();
    result.reserve(v.size());
    for (vec2 pos : v) {
        vec2 new_pos;
        new_pos.row = pos.row + dx;
        new_pos.col = pos.col + dy;
        if (section[new_pos.row][new_pos.col] == '#') {
            new_pos = pos;
        }
        result.push_back(new_pos);
    }
    return result;
}

struct astar_result {
    map<vertex, int64_t> distances;
    optional<vertex> end;

    int64_t distance_to_end() {
        if (end) {
            return distances[*end];
        } else {
            throw runtime_error("failed to reach the end");
        }
    }
};

struct queue_entry {
    vertex v;
    int64_t distance;
    int64_t f;
};

bool operator<(const queue_entry& a, const queue_entry& b) {
    return a.f > b.f;
}

astar_result astar(
    vector<vertex> starts,
    function<bool(vertex&)> should_stop,
    function<int64_t(vertex&)> heuristic
) {
    map<vertex, int64_t> distances;
    map<vertex, int64_t> f;
    optional<vertex> end;
    priority_queue<queue_entry> q;
    auto maybe_push = [&](vertex v, int64_t distance) {
        queue_entry entry;
        entry.v = v;
        entry.distance = distance;
        entry.f = distance + heuristic(v);
        if (f.count(v) == 0 || entry.f < f[v]) {
            distances[v] = entry.distance;
            f[v] = entry.f;
            q.push(entry);
        }
    };
    for (vertex v : starts) {
        maybe_push(v, 0);
    }
    while (!q.empty()) {
        queue_entry entry = q.top();
        q.pop();
        if (entry.f != f[entry.v]) {
            continue;
        }
        if (should_stop(entry.v)) {
            end = entry.v;
            break;
        }
        auto try_direction = [&](int dx, int dy) {
            vertex new_state = go(entry.v, dx, dy);
            maybe_push(new_state, entry.distance + 1);
        };
        try_direction(-1, 0);
        try_direction(1, 0);
        try_direction(0, -1);
        try_direction(0, 1);
    }
    return (astar_result) {
        .distances = distances,
        .end = end,
    };
}

bool is_final_state(vertex& state) {
    for (vec2 pos : state) {
        if (section[pos.row][pos.col] != 'S') {
            return false;
        }
    }
    return true;
}

int64_t solve_section() {
    cerr << "solving section:" << endl;
    for (auto& line : section) {
        cerr << line << endl;
    }
    cerr << endl;
    int64_t section_answer = 0;
    vertex start_state;
    vector<vertex> ss;
    for (int i = 0; i < section.size(); i++) {
        const string& line = section[i];
        for (int j = 0; j < line.length(); j++) {
            if (line[j] == 'S') {
                ss.push_back({{.row = i, .col = j}});
            }
            if (line[j] == '@') {
                start_state.push_back({.row = i, .col = j});
                if (!part2) {
                    section_answer += astar(
                                          {{{.row = i, .col = j}}},
                                          is_final_state,
                                          [&](vertex& state) { return 0; }
                    ).distance_to_end();
                }
            }
        }
    }
    if (part2) {
        map<vec2, int64_t> distance_to_s;
        for (auto kv : astar(
                           ss,
                           [](vertex& state) { return false; },
                           [](vertex& state) { return 0; }
             ).distances) {
            distance_to_s[kv.first[0]] = kv.second;
        };
        section_answer =
            astar({start_state}, is_final_state, [&](vertex& state) {
                int64_t max_distance = 0;
                for (vec2 pos : state) {
                    max_distance = max(max_distance, distance_to_s[pos]);
                }
                return max_distance;
            }).distance_to_end();
    }
    cerr << "section answer = " << section_answer << endl;
    return section_answer;
}

int main(int argc, const char* argv[]) {
    string input_path = "example.txt";
    for (int i = 1; i < argc; i++) {
        string arg = argv[i];
        if (arg == "--part2") {
            part2 = true;
        } else {
            input_path = arg + ".txt";
        }
    }
    ifstream in(input_path);
    string line;
    int64_t answer = 1;
    while (getline(in, line)) {
        if (line == "") {
            answer *= solve_section();
            section.clear();
        }
        section.push_back(line);
    }
    answer *= solve_section();
    cout << "answer = " << answer << endl;
    return 0;
}
