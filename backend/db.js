const fs = require('fs');
const path = require('path');

const DB_PATH = path.join(__dirname, 'data.json');

const readDB = () => {
    if (!fs.existsSync(DB_PATH)) {
        const initialData = { users: [], medicines: [], records: [] };
        fs.writeFileSync(DB_PATH, JSON.stringify(initialData, null, 4));
        return initialData;
    }
    const data = fs.readFileSync(DB_PATH);
    return JSON.parse(data);
};

const writeDB = (data) => {
    fs.writeFileSync(DB_PATH, JSON.stringify(data, null, 4));
};

module.exports = {
    readDB,
    writeDB
};
