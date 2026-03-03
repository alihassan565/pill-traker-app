require('dotenv').config();
const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const morgan = require('morgan');
const { v4: uuidv4 } = require('uuid');
const { readDB, writeDB } = require('./db');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(morgan('dev'));
app.use(bodyParser.json());

// Helper to filter and map data
const getCollection = (name) => readDB()[name];
const saveCollection = (name, data) => {
    const db = readDB();
    db[name] = data;
    writeDB(db);
};

// Basic routes
app.get('/', (req, res) => {
    res.json({ message: 'Medicine Tracker API is running' });
});

// User routes
app.post('/api/users', (req, res) => {
    const users = getCollection('users');
    const newUser = { ...req.body };
    const index = users.findIndex(u => u.uid === newUser.uid);
    if (index !== -1) {
        users[index] = newUser;
    } else {
        users.push(newUser);
    }
    saveCollection('users', users);
    res.status(201).json(newUser);
});

app.get('/api/users/:uid', (req, res) => {
    const user = getCollection('users').find(u => u.uid === req.params.uid);
    if (user) {
        res.json(user);
    } else {
        res.status(404).json({ message: 'User not found' });
    }
});

// Medicine routes
app.get('/api/medicines', (req, res) => {
    const { userId } = req.query;
    let medicines = getCollection('medicines');
    if (userId) {
        medicines = medicines.filter(m => m.userId === userId);
    }
    res.json(medicines);
});

app.post('/api/medicines', (req, res) => {
    const medicines = getCollection('medicines');
    const newMedicine = { ...req.body, id: uuidv4() };
    medicines.push(newMedicine);
    saveCollection('medicines', medicines);
    res.status(201).json(newMedicine);
});

app.put('/api/medicines/:id', (req, res) => {
    const medicines = getCollection('medicines');
    const index = medicines.findIndex(m => m.id === req.params.id);
    if (index !== -1) {
        medicines[index] = { ...medicines[index], ...req.body };
        saveCollection('medicines', medicines);
        res.json(medicines[index]);
    } else {
        res.status(404).json({ message: 'Medicine not found' });
    }
});

app.delete('/api/medicines/:id', (req, res) => {
    let medicines = getCollection('medicines');
    medicines = medicines.filter(m => m.id !== req.params.id);
    saveCollection('medicines', medicines);
    res.status(204).send();
});

// Medicine Records routes
app.get('/api/records', (req, res) => {
    const { userId, medicineId, startDate, endDate } = req.query;
    let records = getCollection('records');

    if (userId) records = records.filter(r => r.userId === userId);
    if (medicineId) records = records.filter(r => r.medicineId === medicineId);

    if (startDate && endDate) {
        const start = new Date(startDate);
        const end = new Date(endDate);
        records = records.filter(r => {
            const date = new Date(r.scheduledTime);
            return date >= start && date < end;
        });
    }

    res.json(records);
});

app.post('/api/records', (req, res) => {
    const records = getCollection('records');
    const newRecord = { ...req.body, id: uuidv4() };
    records.push(newRecord);
    saveCollection('records', records);
    res.status(201).json(newRecord);
});

app.put('/api/records/:id', (req, res) => {
    const records = getCollection('records');
    const index = records.findIndex(r => r.id === req.params.id);
    if (index !== -1) {
        records[index] = { ...records[index], ...req.body };
        saveCollection('records', records);
        res.json(records[index]);
    } else {
        res.status(404).json({ message: 'Record not found' });
    }
});

app.listen(PORT, () => {
    console.log(`Server is running on port ${PORT}`);
});
